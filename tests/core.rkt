#lang racket/base
(require rackunit json "../main.rkt")
(define out (open-output-string))
(define log (open-output-string))
(define requests
  (list (hasheq 'jsonrpc "2.0" 'id 0 'method "initialize"
                'params (hasheq 'protocolVersion "2024-11-05"
                                'capabilities (hasheq)
                                'clientInfo (hasheq 'name "fixture" 'version "1")))
        (hasheq 'jsonrpc "2.0" 'method "notifications/initialized")
        (hasheq 'jsonrpc "2.0" 'id 1 'method "tools/list")
        (hasheq 'jsonrpc "2.0" 'id 2 'method "tools/call"
                'params (hasheq 'name "echo" 'arguments (hasheq 'message "hello")))
        (hasheq 'jsonrpc "2.0" 'id 3 'method "missing")))
(define in (open-output-string))
(for ([r (in-list requests)]) (write-json r in) (newline in))
(display "{bad\n" in)
(serve #:name "fixture" #:version "1" #:in (open-input-string (get-output-string in))
       #:out out #:log log
       #:tools (list (tool "echo" "Echo" (hasheq 'type "object")
                           (lambda (args) (displayln "diagnostic")
                             (text-result (hash-ref args 'message))))))
(define replies (open-input-string (get-output-string out)))
(check-equal? (hash-ref (hash-ref (read-json replies) 'result) 'protocolVersion) "2024-11-05")
(check-equal? (hash-ref (read-json replies) 'id) 1)
(check-equal? (hash-ref (car (hash-ref (hash-ref (read-json replies) 'result) 'content)) 'text) "hello")
(check-equal? (hash-ref (hash-ref (read-json replies) 'error) 'code) -32601)
(check-equal? (hash-ref (hash-ref (read-json replies) 'error) 'code) -32700)
(check-true (eof-object? (read-json replies)))
(check-equal? (get-output-string log) "diagnostic\n")
