
require "cgi"

module Materials
  class InlineFormatter

    # 対応するインライン装飾
    INLINE_PATTERN = /
      `([^`\n]+)` |
      \*\*([^*\n]+)\*\* |
      \*([^*\n]+)\* |
      \{\{(underline|sup|sub):([^{}\n]+)\}\}
    /x.freeze

    INLINE_TAGS = {
      "underline" => "u",
      "sup" => "sup",
      "sub" => "sub"
    }.freeze

    # 文字列を表示用HTMLへ変換
    def self.format(content, format: "plain")

      text = content.to_s

      case format
      when "plain"
        escape(text)

      when "markdown"
        format_markdown(text)

      else
        raise ArgumentError, "未対応の文章形式です。"
      end

    end

    # 文章中の装飾を変換
    def self.format_markdown(text)

      result = +""
      position = 0

      text.to_enum(:scan, INLINE_PATTERN).each do

        match = Regexp.last_match

        # 装飾されていない部分
        result << escape(
          text[position...match.begin(0)]
        )

        if match[1]

          result << "<code>"
          result << escape(match[1])
          result << "</code>"

        elsif match[2]

          result << "<strong>"
          result << escape(match[2])
          result << "</strong>"

        elsif match[3]

          result << "<em>"
          result << escape(match[3])
          result << "</em>"

        elsif match[4]

          tag = INLINE_TAGS.fetch(match[4])

          result << "<#{tag}>"
          result << escape(match[5])
          result << "</#{tag}>"

        end

        position = match.end(0)

      end

      # 最後に残った通常の文章
      result << escape(text[position..])

      result

    end

    # HTMLとして解釈されないように変換
    def self.escape(text)

      CGI.escapeHTML(text.to_s)

    end

    private_class_method :format_markdown, :escape

  end
end
