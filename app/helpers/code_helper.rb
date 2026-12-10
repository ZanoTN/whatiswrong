# Server-side syntax highlighting: Rouge for code and JSON, a small formatter for backtraces.
# Colors come from the --code-* tokens in application.css, so they follow the theme.
module CodeHelper
  # Frames from gems, the standard library or the runtime: shown muted to make app frames stand out
  LIBRARY_FRAME = %r{/gems/|/ruby/\d|<internal:|node_modules/|node:internal|/usr/lib/|site-packages/|/vendor/|\(native\)}

  # "File "/app/x.py", line 42" (Python) or "path:line[:column]" (Ruby, JavaScript, Java, ...)
  FRAME_LOCATIONS = [
    /File "(?<path>[^"]+)", line (?<line>\d+)/,
    /(?<path><[^>\s]+>|[^\s()"'`<>]+?):(?<line>\d+)(?::(?<column>\d+))?/
  ].freeze

  # in 'Foo#bar' / in `bar' (Ruby), at Foo.bar ( (JavaScript), , in bar (Python)
  FRAME_METHODS = [
    /(?<=in [`'])[^'`]+(?=')/,
    /(?<=\bat )[^\s(]+(?= \()/,
    /(?<=, in )\S+\s*\z/
  ].freeze

  # Highlights code in one of Rouge's languages (ruby, javascript, json, bash, cpp, ...)
  def highlight_code(code, language)
    lexer = Rouge::Lexer.find(language.to_s) || Rouge::Lexers::PlainText
    # Rouge escapes the token values
    Rouge::Formatters::HTML.new.format(lexer.lex(code)).html_safe # rubocop:disable Rails/OutputSafety
  end

  # Pretty-prints and highlights JSON; any other text is shown as it is
  def highlight_json(string)
    return "" if string.blank?

    highlight_code(JSON.pretty_generate(JSON.parse(string)), :json)
  rescue JSON::ParserError
    string
  end

  # Backtraces arrive as plain text or as a JSON array of frames: one highlighted frame per line
  def highlight_backtrace(backtrace)
    return "" if backtrace.blank?

    frames = begin
      parsed = JSON.parse(backtrace)
      return highlight_code(JSON.pretty_generate(parsed), :json) if parsed.is_a?(Hash)

      parsed.is_a?(Array) ? parsed.map(&:to_s) : parsed.to_s.lines(chomp: true)
    rescue JSON::ParserError
      backtrace.lines(chomp: true)
    end

    safe_join(frames.map { |frame| highlight_frame(frame) }, "\n")
  end

  private
    def highlight_frame(frame)
      match = FRAME_LOCATIONS.lazy.filter_map { |pattern| pattern.match(frame) }.first
      return frame unless match

      parts = []
      position = 0
      match.names.each do |name|
        next unless match[name]

        parts << highlight_frame_text(frame[position...match.begin(name)])
        parts << (name == "path" ? frame_path(match[name]) : tag.span(match[name], class: "bt-lineno"))
        position = match.end(name)
      end
      parts << highlight_frame_text(frame[position..])

      tag.span(safe_join(parts), class: [ "bt-frame", ("bt-lib" if frame.match?(LIBRARY_FRAME)) ])
    end

    # Directory muted, file name in evidence
    def frame_path(path)
      directory, _, file = path.rpartition("/")
      safe_join([ (tag.span("#{directory}/", class: "bt-dir") if directory.present?), tag.span(file, class: "bt-file") ])
    end

    def highlight_frame_text(text)
      match = FRAME_METHODS.lazy.filter_map { |pattern| pattern.match(text) }.first
      return text unless match

      safe_join([ match.pre_match, tag.span(match[0], class: "bt-method"), match.post_match ])
    end
end
