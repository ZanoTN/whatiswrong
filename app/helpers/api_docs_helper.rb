# Data shared by the API docs page (HTML) and its Markdown version
module ApiDocsHelper
  API_KEY_PLACEHOLDER = "YOUR_API_KEY".freeze

  # [ name, type, required ]
  API_DOCS_FIELDS = [
    [ "key", "string", true ],
    [ "level", "string", true ],
    [ "message", "string", true ],
    [ "backtrace", "string | JSON", false ],
    [ "context", "string | JSON", false ],
    [ "occurred_at", "string (ISO 8601)", false ]
  ].freeze

  # [ status, badge class ]
  API_DOCS_RESPONSES = [ [ 201, "success" ], [ 400, "warning" ], [ 401, "error" ], [ 422, "error" ] ].freeze

  def api_docs_endpoint
    "#{request.base_url}/api/v1/message"
  end

  # Code examples: { "Name" => [ rouge language, code ] }
  def api_docs_examples(endpoint, api_key)
    {
      "cURL" => [ "bash", <<~CODE ],
        curl --request PUT '#{endpoint}' \\
          --header 'Content-Type: application/json' \\
          --data '{
            "key": "#{api_key}",
            "level": "error",
            "message": "Something went wrong",
            "backtrace": "app/models/user.rb:42",
            "context": { "user_id": 1 },
            "occurred_at": "2025-12-23T16:12:24+00:00"
          }'
      CODE
      "Bash (script / cron)" => [ "bash", <<~CODE ],
        #!/usr/bin/env bash
        # Requires jq, to build the JSON safely
        set -Eeuo pipefail

        report_error() {
          local exit_code=$1 line=$2 command=$3
          curl --silent --max-time 5 --request PUT '#{endpoint}' \\
            --header 'Content-Type: application/json' \\
            --data "$(jq -n \\
              --arg key '#{api_key}' \\
              --arg message "'$command' failed with exit code $exit_code" \\
              --arg backtrace "$0:$line" \\
              --arg host "$(hostname)" \\
              '{key: $key, level: "error", message: $message, backtrace: $backtrace, context: {host: $host}}')" \\
            > /dev/null || true
        }

        trap 'report_error $? $LINENO "$BASH_COMMAND"' ERR
      CODE
      "JavaScript (Express.js)" => [ "javascript", <<~CODE ],
        app.use((err, req, res, next) => {
          fetch("#{endpoint}", {
            method: "PUT",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({
              key: "#{api_key}",
              level: "error",
              message: err.message,
              backtrace: err.stack,
              context: { url: req.originalUrl },
              occurred_at: new Date().toISOString()
            })
          }).catch(() => {});

          res.status(500).end();
        });
      CODE
      "Node.js (script / worker)" => [ "javascript", <<~CODE ],
        async function reportError(error) {
          try {
            await fetch("#{endpoint}", {
              method: "PUT",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({
                key: "#{api_key}",
                level: "error",
                message: String(error?.message ?? error),
                backtrace: error?.stack,
                context: { script: process.argv[1], pid: process.pid },
                occurred_at: new Date().toISOString()
              }),
              signal: AbortSignal.timeout(5000)
            });
          } catch {}
        }

        for (const event of ["uncaughtException", "unhandledRejection"]) {
          process.on(event, async (error) => {
            console.error(error);
            await reportError(error);
            process.exit(1);
          });
        }
      CODE
      "TypeScript (Payload CMS)" => [ "typescript", <<~CODE ],
        // payload.config.ts
        import { buildConfig } from "payload";

        export default buildConfig({
          // ...
          hooks: {
            afterError: [
              async ({ error, req }) => {
                await fetch("#{endpoint}", {
                  method: "PUT",
                  headers: { "Content-Type": "application/json" },
                  body: JSON.stringify({
                    key: "#{api_key}",
                    level: "error",
                    message: error.message,
                    backtrace: error.stack,
                    context: { url: req.url },
                    occurred_at: new Date().toISOString()
                  })
                }).catch(() => {});
              }
            ]
          }
        });
      CODE
      "JavaScript (Strapi)" => [ "javascript", <<~CODE ],
        // src/middlewares/report-errors.js
        // then add "global::report-errors" after "strapi::errors" in config/middlewares.js
        module.exports = () => async (ctx, next) => {
          try {
            await next();
          } catch (err) {
            fetch("#{endpoint}", {
              method: "PUT",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({
                key: "#{api_key}",
                level: "error",
                message: err.message,
                backtrace: err.stack,
                context: { method: ctx.method, url: ctx.url },
                occurred_at: new Date().toISOString()
              })
            }).catch(() => {});

            throw err;
          }
        };
      CODE
      "Ruby on Rails" => [ "ruby", <<~CODE ],
        class ApplicationController < ActionController::Base
          rescue_from StandardError, with: :handle_error

          private

          def handle_error(error)
            Faraday.put("#{endpoint}") do |req|
              req.headers["Content-Type"] = "application/json"
              req.body = {
                key: "#{api_key}",
                level: "error",
                message: error.message,
                backtrace: error.backtrace,
                context: { path: request.fullpath },
                occurred_at: Time.now.utc.iso8601
              }.to_json
            end

            head :internal_server_error
          end
        end
      CODE
      "Ruby on Rails (Solid Queue)" => [ "ruby", <<~CODE ],
        # app/services/whatiswrong.rb
        module Whatiswrong
          def self.report(error, context = {})
            Faraday.new(request: { timeout: 5 }).put("#{endpoint}") do |req|
              req.headers["Content-Type"] = "application/json"
              req.body = {
                key: "#{api_key}",
                level: "error",
                message: error.message,
                backtrace: error.backtrace,
                context: context,
                occurred_at: Time.now.utc.iso8601
              }.to_json
            end
          rescue StandardError
            nil # never let reporting break a job
          end
        end

        # app/jobs/application_job.rb: errors raised by jobs
        class ApplicationJob < ActiveJob::Base
          around_perform :report_errors

          private

          def report_errors
            yield
          rescue StandardError => error
            Whatiswrong.report(error, job: self.class.name, job_id: job_id, queue: queue_name, executions: executions)
            raise # keeps retry_on / discard_on and the failed jobs list of Solid Queue
          end
        end

        # config/application.rb, inside the Application class: errors of Solid Queue itself
        # (workers, dispatcher, scheduler), by default only sent to Rails.error
        config.solid_queue.on_thread_error = ->(error) do
          Rails.error.report(error, handled: false)
          Whatiswrong.report(error, source: "solid_queue")
        end
      CODE
      "Python (script)" => [ "python", <<~CODE ],
        import json
        import sys
        import traceback
        import urllib.request
        from datetime import datetime, timezone


        def report_error(exc_type, exc, tb):
            payload = {
                "key": "#{api_key}",
                "level": "error",
                "message": f"{exc_type.__name__}: {exc}",
                "backtrace": "".join(traceback.format_exception(exc_type, exc, tb)),
                "context": {"script": sys.argv[0]},
                "occurred_at": datetime.now(timezone.utc).isoformat(),
            }
            request = urllib.request.Request(
                "#{endpoint}",
                data=json.dumps(payload).encode(),
                headers={"Content-Type": "application/json"},
                method="PUT",
            )
            try:
                urllib.request.urlopen(request, timeout=5)
            except Exception:
                pass

            sys.__excepthook__(exc_type, exc, tb)


        sys.excepthook = report_error
      CODE
      "Python (FastAPI)" => [ "python", <<~CODE ],
        import traceback
        from datetime import datetime, timezone

        import httpx
        from fastapi import FastAPI, Request
        from fastapi.responses import JSONResponse

        app = FastAPI()


        @app.exception_handler(Exception)
        async def report_error(request: Request, exc: Exception):
            try:
                async with httpx.AsyncClient(timeout=5) as client:
                    await client.put("#{endpoint}", json={
                        "key": "#{api_key}",
                        "level": "error",
                        "message": str(exc),
                        "backtrace": "".join(traceback.format_exception(exc)),
                        "context": {"path": request.url.path},
                        "occurred_at": datetime.now(timezone.utc).isoformat(),
                    })
            except httpx.HTTPError:
                pass

            return JSONResponse(status_code=500, content={"detail": "Internal Server Error"})
      CODE
      "Python (Django)" => [ "python", <<~CODE ],
        # myproject/middleware.py
        # then add "myproject.middleware.WhatIsWrongMiddleware" to MIDDLEWARE in settings.py
        import json
        import traceback
        import urllib.request
        from datetime import datetime, timezone


        class WhatIsWrongMiddleware:
            def __init__(self, get_response):
                self.get_response = get_response

            def __call__(self, request):
                return self.get_response(request)

            def process_exception(self, request, exception):
                payload = {
                    "key": "#{api_key}",
                    "level": "error",
                    "message": str(exception),
                    "backtrace": "".join(traceback.format_exception(exception)),
                    "context": {"method": request.method, "path": request.path},
                    "occurred_at": datetime.now(timezone.utc).isoformat(),
                }
                report = urllib.request.Request(
                    "#{endpoint}",
                    data=json.dumps(payload).encode(),
                    headers={"Content-Type": "application/json"},
                    method="PUT",
                )
                try:
                    urllib.request.urlopen(report, timeout=5)
                except Exception:
                    pass

                return None  # Django handles the error as usual
      CODE
      "PHP (Laravel)" => [ "php", <<~CODE ],
        // bootstrap/app.php
        use Illuminate\\Foundation\\Configuration\\Exceptions;
        use Illuminate\\Support\\Facades\\Http;

        return Application::configure(basePath: dirname(__DIR__))
            // ...
            ->withExceptions(function (Exceptions $exceptions) {
                $exceptions->report(function (Throwable $e) {
                    try {
                        Http::timeout(5)->put('#{endpoint}', [
                            'key' => '#{api_key}',
                            'level' => 'error',
                            'message' => $e->getMessage(),
                            'backtrace' => $e->getTraceAsString(),
                            'context' => ['url' => app()->runningInConsole() ? null : request()->fullUrl()],
                            'occurred_at' => now()->toIso8601String(),
                        ]);
                    } catch (Throwable) {
                        // never let reporting break the application
                    }
                });
            })
            ->create();
      CODE
      "Go (net/http)" => [ "go", <<~CODE ],
        func reportError(message, backtrace, method, path string) {
            payload, _ := json.Marshal(map[string]any{
                "key":         "#{api_key}",
                "level":       "error",
                "message":     message,
                "backtrace":   backtrace,
                "context":     map[string]string{"method": method, "path": path},
                "occurred_at": time.Now().UTC().Format(time.RFC3339),
            })

            req, err := http.NewRequest(http.MethodPut, "#{endpoint}", bytes.NewReader(payload))
            if err != nil {
                return
            }
            req.Header.Set("Content-Type", "application/json")

            client := &http.Client{Timeout: 5 * time.Second}
            if resp, err := client.Do(req); err == nil {
                resp.Body.Close()
            }
        }

        // ReportErrors reports panics, then answers 500
        func ReportErrors(next http.Handler) http.Handler {
            return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
                defer func() {
                    if rec := recover(); rec != nil {
                        if rec == http.ErrAbortHandler {
                            panic(rec)
                        }
                        go reportError(fmt.Sprint(rec), string(debug.Stack()), r.Method, r.URL.Path)
                        http.Error(w, "Internal Server Error", http.StatusInternalServerError)
                    }
                }()
                next.ServeHTTP(w, r)
            })
        }
      CODE
      "Java (Spring Boot)" => [ "java", <<~CODE ],
        // Reports unhandled exceptions, then lets Spring handle them as usual
        @Component
        @Order(Ordered.HIGHEST_PRECEDENCE)
        public class WhatIsWrongReporter implements HandlerExceptionResolver {

            private final HttpClient client = HttpClient.newBuilder()
                .connectTimeout(Duration.ofSeconds(5))
                .build();
            private final ObjectMapper mapper = new ObjectMapper();

            @Override
            public ModelAndView resolveException(HttpServletRequest request, HttpServletResponse response,
                                                 Object handler, Exception ex) {
                if (ex instanceof ErrorResponse) return null; // 4xx such as 404 or 400: not a bug

                try {
                    StringWriter backtrace = new StringWriter();
                    ex.printStackTrace(new PrintWriter(backtrace));

                    Map<String, Object> payload = Map.of(
                        "key", "#{api_key}",
                        "level", "error",
                        "message", String.valueOf(ex.getMessage()),
                        "backtrace", backtrace.toString(),
                        "context", Map.of("method", request.getMethod(), "path", request.getRequestURI()),
                        "occurred_at", Instant.now().toString()
                    );

                    HttpRequest report = HttpRequest.newBuilder(URI.create("#{endpoint}"))
                        .timeout(Duration.ofSeconds(5))
                        .header("Content-Type", "application/json")
                        .PUT(HttpRequest.BodyPublishers.ofString(mapper.writeValueAsString(payload)))
                        .build();
                    client.sendAsync(report, HttpResponse.BodyHandlers.discarding());
                } catch (Exception ignored) {
                    // never let reporting break the application
                }

                return null;
            }
        }
      CODE
      "C++ (ESP32)" => [ "cpp", <<~CODE ]
        void sendError(String message, String backtrace = "") {
          if (WiFi.status() != WL_CONNECTED) return;

          HTTPClient http;
          http.begin("#{endpoint}");
          http.addHeader("Content-Type", "application/json");

          // occurred_at omitted: the server uses the time of arrival
          String payload = "{";
          payload += "\\"key\\":\\"#{api_key}\\",";
          payload += "\\"level\\":\\"error\\",";
          payload += "\\"message\\":\\"" + message + "\\",";
          payload += "\\"backtrace\\":\\"" + backtrace + "\\",";
          payload += "\\"context\\":\\"ESP32\\"";
          payload += "}";

          int httpResponseCode = http.PUT(payload);
          Serial.println("HTTP Response: " + String(httpResponseCode));

          http.end();
        }
      CODE
    }
  end

  # Prompt to paste into a coding assistant: it adds error reporting to the user's project
  def api_docs_ai_prompt(endpoint, key, docs_url)
    <<~PROMPT
      Integrate error reporting to WhatIsWrong into this project.

      WhatIsWrong collects error messages from applications over HTTP. Every unhandled error or exception of this project must be sent to it.
      Full API documentation, with examples for several languages and frameworks: #{docs_url}
      If you cannot open that URL (network restrictions, authentication, or no web access), do not guess: ask me to paste the text of that Markdown documentation directly into the chat, and wait for it.

      ## API
      - Request: PUT #{endpoint}
      - Header: Content-Type: application/json
      - JSON body:
        - key (string, required): the application's API key: #{key.present? ? "\"#{key}\"" : "not known yet, use the placeholder \"#{API_KEY_PLACEHOLDER}\""}
        - level (string, required): one of "error", "warning", "info" (use "error" for unhandled exceptions)
        - message (string, required): the error message
        - backtrace (string or JSON, optional): the stack trace
        - context (string or JSON, optional): useful details such as URL, HTTP method, job or task name, user id. Never include passwords, tokens, cookies or other secrets.
        - occurred_at (string, ISO 8601, optional): when the error happened; if omitted, the time of arrival is used
      - Responses: 201 saved; 400 level or message missing, or invalid level; 401 API key missing or invalid; 422 the message could not be saved.

      ## Requirements
      1. Detect the language and framework of this project and hook into its global error handling (middleware, exception handler, error hook, process-level handler...), so that every unhandled error is reported once, without duplicates. If the project runs background jobs or workers, report their failures too.
      2. Before changing anything, tell me what you found. If you are not sure which language, framework or error handling mechanism to hook into, ask me instead of guessing. If you find more than one (e.g. a backend and a frontend, an API and a worker, several apps in a monorepo), list them and ask me whether to integrate all of them or only some, and wait for my answer.
      3. Keep the existing error behavior unchanged: status codes, responses, logging, re-raising.
      4. Reporting must never break or slow down the application: send the request in the background or with a short timeout, swallow any failure of the request itself, and never report errors raised while reporting.
      5. Read the endpoint and the API key from environment variables (WHATISWRONG_URL and WHATISWRONG_API_KEY) instead of hard-coding them; if they are not set, skip reporting. If the project has an example environment file, add both variables there, with the endpoint above and a placeholder for the key: the real key is a secret and must never be committed.
      6. Use an HTTP client already available in the project or its standard library; add a dependency only if there is no alternative.
      7. When done, briefly list the files you changed, the environment variables to set, and how to trigger a test error to check that it arrives in WhatIsWrong.
    PROMPT
  end
end
