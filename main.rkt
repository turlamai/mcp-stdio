#lang racket/base
(require json racket/list racket/port)
(provide (struct-out tool) serve text-result)
(struct tool (name description schema handler) #:transparent)
(define (text-result text #:error? [error? #f])
  (hasheq 'content (list (hasheq 'type "text" 'text text)) 'isError error?))
;; Retain at most limit bytes, draining oversized frames through LF.
(define (bounded-line in limit)
  (define buf (open-output-bytes))
  (let loop ([n 0] [oversized? #f])
    (define b (read-byte in))
    (cond
      [(or (eof-object? b) (= b 10))
       (cond [oversized? 'oversized]
             [(and (eof-object? b) (zero? n)) eof]
             [else (get-output-bytes buf)])]
      [(>= n limit) (loop n #t)]
      [else (write-byte b buf) (loop (add1 n) #f)])))
(define (serve #:name name #:version version #:tools tools
               #:in [in (current-input-port)] #:out [out (current-output-port)]
               #:log [log (current-error-port)]
               #:max-frame-bytes [limit (* 1024 1024)]
               #:on-tool-attempt [on-attempt (lambda (name args) (void))])
  (unless (exact-positive-integer? limit)
    (raise-argument-error 'serve "exact-positive-integer?" limit))
  (unless (and (procedure? on-attempt) (procedure-arity-includes? on-attempt 2))
    (raise-argument-error 'serve "procedure accepting two arguments" on-attempt))
  (define phase 'new)
  (define registry (make-hash))
  (for ([t (in-list tools)])
    (when (hash-has-key? registry (tool-name t))
      (error 'serve "duplicate tool name"))
    (hash-set! registry (tool-name t) t))
  (define (send id key value)
    (write-json (hasheq 'jsonrpc "2.0" 'id id key value) out)
    (newline out) (flush-output out))
  (define (fail id code message)
    (send id 'error (hasheq 'code code 'message message)))
  (define (valid-initialize? params)
    (define client (hash-ref params 'clientInfo #f))
    (and (string? (hash-ref params 'protocolVersion #f))
         (hash? (hash-ref params 'capabilities #f))
         (hash? client)
         (string? (hash-ref client 'name #f))
         (string? (hash-ref client 'version #f))))
  (define (handle req)
    (cond
      [(not (and (hash? req) (equal? (hash-ref req 'jsonrpc #f) "2.0")
                 (string? (hash-ref req 'method #f))))
       (fail 'null -32600 "Invalid Request")]
      [(not (hash-has-key? req 'id))
       (when (and (eq? phase 'initializing)
                  (equal? (hash-ref req 'method) "notifications/initialized")
                  (hash? (hash-ref req 'params (hasheq))))
         (set! phase 'ready))]
      [else
       (define id (hash-ref req 'id))
       (define params (hash-ref req 'params (hasheq)))
       (define (reply result) (send id 'result result))
       (cond
         [(not (or (string? id) (exact-integer? id) (eq? id 'null)))
          (fail 'null -32600 "Invalid Request")]
         [(not (hash? params)) (fail id -32602 "Invalid params")]
         [(and (equal? (hash-ref req 'method) "initialize")
               (not (eq? phase 'new)))
          (fail id -32600 "Already initialized")]
         [(and (equal? (hash-ref req 'method) "initialize")
               (not (valid-initialize? params)))
          (fail id -32602 "Invalid initialization parameters")]
         [(and (member (hash-ref req 'method) '("tools/list" "tools/call"))
               (not (eq? phase 'ready)))
          (fail id -32000 "Server not initialized")]
         [else
          (case (string->symbol (hash-ref req 'method))
            [(initialize)
             (set! phase 'initializing)
             (reply (hasheq 'protocolVersion "2024-11-05"
                            'capabilities (hasheq 'tools (hasheq))
                            'serverInfo (hasheq 'name name 'version version)))]
            [(ping) (reply (hasheq))]
            [(tools/list)
             (reply (hasheq 'tools
                            (for/list ([t (in-list tools)])
                              (hasheq 'name (tool-name t)
                                      'description (tool-description t)
                                      'inputSchema (tool-schema t)))))]
            [(tools/call)
             (define requested-name (hash-ref params 'name #f))
             (define t (hash-ref registry requested-name #f))
             (define args (hash-ref params 'arguments (hasheq)))
             ;; Observe rejected names as well as registered tools. A failed
             ;; audit callback prevents dispatch and never leaks its exception.
             (define observed?
               (with-handlers ([exn:fail? (lambda (_) #f)])
                 (parameterize ([current-output-port log] [current-error-port log])
                   (on-attempt requested-name args)
                   #t)))
             (cond
               [(not observed?) (fail id -32603 "Tool attempt observer failed")]
               [(not (and t (hash? args))) (fail id -32602 "Invalid tool or arguments")]
               [else
                (define result
                  (with-handlers ([exn:fail? (lambda (_)
                                               (text-result "Tool execution failed" #:error? #t))])
                    (parameterize ([current-output-port log] [current-error-port log])
                      (define v ((tool-handler t) args))
                      (unless (jsexpr? v) (error 'serve "invalid tool result"))
                      v)))
                (reply result)])]
            [else (fail id -32601 "Method not found")])])]))
  (let loop ()
    (define line (bounded-line in limit))
    (unless (eof-object? line)
      (cond [(eq? line 'oversized) (fail 'null -32600 "Frame too large")]
            [(not (regexp-match? #px#"^\\s*$" line))
        (define parsed
          (with-handlers ([exn:fail? (lambda (_) #f)])
            (define p (open-input-bytes line))
            (define v (read-json p))
            (if (regexp-match? #px#"^\\s*$" (port->bytes p))
                (cons #t v) #f)))
        (if parsed (handle (cdr parsed)) (fail 'null -32700 "Parse error"))])
      (loop))))
