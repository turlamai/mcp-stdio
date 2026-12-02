#lang racket/base
(require json racket/list racket/port)
(provide (struct-out tool) serve text-result)
(struct tool (name description schema handler) #:transparent)
(define (text-result text #:error? [error? #f])
  (hasheq 'content (list (hasheq 'type "text" 'text text)) 'isError error?))
(define (serve #:name name #:version version #:tools tools
               #:in [in (current-input-port)] #:out [out (current-output-port)]
               #:log [log (current-error-port)])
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
  (define (handle req)
    (cond
      [(not (and (hash? req) (equal? (hash-ref req 'jsonrpc #f) "2.0")
                 (string? (hash-ref req 'method #f))))
       (fail 'null -32600 "Invalid Request")]
      [(not (hash-has-key? req 'id)) (void)]
      [else
       (define id (hash-ref req 'id))
       (define params (hash-ref req 'params (hasheq)))
       (define (reply result) (send id 'result result))
       (cond
         [(not (or (string? id) (exact-integer? id) (eq? id 'null)))
          (fail 'null -32600 "Invalid Request")]
         [(not (hash? params)) (fail id -32602 "Invalid params")]
         [else
          (case (string->symbol (hash-ref req 'method))
            [(initialize)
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
             (define t (hash-ref registry (hash-ref params 'name #f) #f))
             (define args (hash-ref params 'arguments (hasheq)))
             (cond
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
    (define line (read-bytes-line in 'any))
    (unless (eof-object? line)
      (unless (regexp-match? #px#"^\\s*$" line)
        (define parsed
          (with-handlers ([exn:fail? (lambda (_) #f)])
            (define p (open-input-bytes line))
            (define v (read-json p))
            (if (regexp-match? #px#"^\\s*$" (port->bytes p))
                (cons #t v) #f)))
        (if parsed (handle (cdr parsed)) (fail 'null -32700 "Parse error")))
      (loop))))
