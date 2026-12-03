#lang racket/base
(require rackunit json "../main.rkt")

;; Exercise the existing FlashPilot wire contract without importing its
;; engine, opening a transport, reading a file or sending an ECU request.
(define schema
  (hasheq 'type "object"
          'properties (hasheq 'plan_json
                              (hasheq 'type "string"
                                      'description "Flash plan as a JSON string"))
          'required '("plan_json")
          'additionalProperties #f))
(define description
  "Lint a flash plan (JSON text): segment overlap, empty segments, missing data/file, gaps. Run this before flashing; errors mean the plan must not flash.")
(define payload (hasheq 'ok #t 'valid #t 'segments 1 'issues '()))
(define calls 0)
(define input (open-output-string))
(for ([request
       (in-list
        (list
         (hasheq 'jsonrpc "2.0" 'id 1 'method "initialize"
                 'params (hasheq 'protocolVersion "2024-11-05"
                                 'capabilities (hasheq)
                                 'clientInfo (hasheq 'name "fixture" 'version "1")))
         (hasheq 'jsonrpc "2.0" 'method "notifications/initialized")
         (hasheq 'jsonrpc "2.0" 'id 2 'method "tools/list")
         (hasheq 'jsonrpc "2.0" 'id 3 'method "tools/call"
                 'params (hasheq 'name "flashpilot_validate"
                                 'arguments (hasheq 'plan_json "{}")))
         (hasheq 'jsonrpc "2.0" 'id 4 'method "tools/call"
                 'params (hasheq 'name "flashpilot_validate"
                                 'arguments (hasheq)))
         (hasheq 'jsonrpc "2.0" 'id 5 'method "ping")))])
  (write-json request input)
  (newline input))
(define output (open-output-string))
(serve #:name "flashpilot" #:version "0.1.0"
       #:in (open-input-string (get-output-string input))
       #:out output
       #:tools
       (list (tool "flashpilot_validate" description schema
                   (lambda (args)
                     (set! calls (add1 calls))
                     (unless (string? (hash-ref args 'plan_json #f))
                       (error 'fixture "missing plan"))
                     ;; Preserve the product's JSON-in-text success envelope.
                     (hasheq 'content
                             (list (hasheq 'type "text"
                                           'text (jsexpr->string payload))))))))
(define replies (open-input-string (get-output-string output)))
(define (result id)
  (define response (read-json replies))
  (check-equal? (hash-ref response 'id) id)
  (hash-ref response 'result))
(check-equal? (hash-ref (result 1) 'serverInfo)
              (hasheq 'name "flashpilot" 'version "0.1.0"))
(check-equal? (hash-ref (result 2) 'tools)
              (list (hasheq 'name "flashpilot_validate"
                            'description description 'inputSchema schema)))
(define success (result 3))
(check-equal? (string->jsexpr (hash-ref (car (hash-ref success 'content)) 'text))
              payload)
(check-false (hash-has-key? success 'isError))
(check-true (hash-ref (result 4) 'isError))
(check-equal? (result 5) (hasheq))
(check-equal? calls 2)
(check-true (eof-object? (read-json replies)))
