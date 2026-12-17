module Materials
  class CodeLinkFormatter

    def initialize(block)
      @block = block
      @code = block.fetch("code")
      @items = block.fetch("items")

      @formatted_code =
        Materials::CodeFormatter.new(@code).format
    end

    def format
      @formatted_code[:lines].each_with_object({}) do |line, result|

        ranges = build_ranges(line)

        next if ranges.empty?

        result[line[:number]] =
          build_segments(line[:text], ranges)

      end
    end

    private

    # 各処理が強調する文字列の範囲を取得する
    def build_ranges(line)
      ranges = []

      @items.each do |item|

        item.fetch("targets").each do |target|

          next unless target["line"] == line[:number]
          next unless target.key?("text")

          text = target.fetch("text")
          occurrence = target.fetch("occurrence", 1)

          start_position = find_position(
            line[:original_text],
            text,
            occurrence
          )

          next if start_position.nil?

          # スコープ線として表示されるインデントを除く
          removed_indent =
            line[:original_text].length -
            line[:text].length

          start_position -= removed_indent

          end_position =
            start_position + text.length

          next if start_position.negative?
          next if end_position > line[:text].length

          ranges << {
            start: start_position,
            finish: end_position,
            item_id: item.fetch("id")
          }

        end

      end

      ranges
    end

    # 指定された出現順の文字列を検索する
    def find_position(source, text, occurrence)
      offset = 0
      position = nil

      occurrence.times do

        position = source.index(text, offset)

        return nil if position.nil?

        offset = position + 1

      end

      position
    end

    # すべての強調範囲の境界で文字列を分割する
    def build_segments(text, ranges)
      boundaries = [0, text.length]

      ranges.each do |range|

        boundaries << range[:start]
        boundaries << range[:finish]

      end

      boundaries.uniq.sort.each_cons(2).map do |start_position, end_position|

        item_ids = ranges.select do |range|

          range[:start] <= start_position &&
            end_position <= range[:finish]

        end.map do |range|

          range[:item_id]

        end.uniq

        {
          text: text[start_position...end_position],
          item_ids: item_ids
        }

      end
    end

  end
end