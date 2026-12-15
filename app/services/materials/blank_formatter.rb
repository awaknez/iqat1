module Materials
  class BlankFormatter

    TOKEN_PATTERN = /\{\{blank:([A-Za-z][A-Za-z0-9]*)\}\}/.freeze

    DEFAULT_SIZE = "medium"

    def initialize(blanks = [])

      @definitions = {}

      blanks.each do |blank|

        @definitions[blank.fetch("id")] = {
          id: blank.fetch("id"),
          label: blank.fetch("label"),
          size: blank.fetch("size", DEFAULT_SIZE)
        }

      end

    end

    # 空欄IDから空欄の定義を取得する
    def find(id)

      @definitions[id]

    end

    # 文字列を通常の文字列と空欄に分割する
    def tokenize(content)

      text = content.to_s

      tokens = []
      position = 0

      text.to_enum(:scan, TOKEN_PATTERN).each do

        match = Regexp.last_match

        definition = find(match[1])

        # 定義されていない記号は文字列として残す
        next unless definition

        if match.begin(0) > position

          tokens << {
            type: "text",
            content: text[position...match.begin(0)]
          }

        end

        tokens << {
          type: "blank",
          blank: definition
        }

        position = match.end(0)

      end

      if position < text.length

        tokens << {
          type: "text",
          content: text[position..]
        }

      end

      tokens

    end

  end
end