module Preexam
  # P-5-01F: 保存済みの教材JSONを変更せず、小問の表示範囲を作る。
  # 分割はトップレベルの見出し（level 2、問1｜…）を境界とする。
  # 不明確な構造は nil を返し、従来の一括表示を使用する。
  class QuestionPages
    HEADING_PATTERN = /\A問([1-9][0-9]*)(?:[ \u3000]*[｜|：:][ \u3000]*.+)?\z/.freeze

    def self.build(document, blanks)
      new(document, blanks).build
    end

    def initialize(document, blanks)
      @document = document
      @blanks = blanks
    end

    def build
      return unless @document.is_a?(Hash) &&
                    @blanks.is_a?(Array) && @blanks.any?
      return unless Materials::Validator.new(@document).valid?

      blocks = @document["blocks"]
      intro = []
      pages = []

      blocks.each do |block|
        number = page_number(block)
        # 規約外の小問見出しを前の小問へ誤って結合しない。
        if block["type"] == "heading" && block["level"] == 2 &&
           block["content"].to_s.match?(/\A問[0-9０-９]/) && !number
          return
        end
        if number
          return unless number == pages.length + 1

          pages << { number: number, title: block["content"], blocks: [] }
        elsif pages.empty?
          intro << block
        else
          pages.last[:blocks] << block
        end
      end

      return if pages.length < 2
      return unless collect_blanks(intro).empty?

      expected = @blanks.map { |blank| [blank["id"], blank["label"]] }.to_h
      return unless expected.size == @blanks.size

      seen = {}
      pages.each do |page|
        definitions = collect_blanks(page[:blocks])
        return if definitions.empty?

        # 同じ空欄が別の小問にある場合は回答位置が曖昧になるため分割しない。
        definitions.each do |id, label|
          return if seen.key?(id) || expected[id] != label
          seen[id] = label
        end

        page[:blanks] = @blanks.select { |blank| definitions.key?(blank["id"]) }
      end

      return unless seen == expected

      { intro: intro, pages: pages }
    end

    private

    def page_number(block)
      return unless block["type"] == "heading" && block["level"] == 2

      match = HEADING_PATTERN.match(block["content"].to_s)
      match && match[1].to_i
    end

    # RegistrationValidatorと同じ空欄定義の収集方法。
    # 同じ小問内の反復出現は1空欄。ラベル不一致は分割せず戻す。
    def collect_blanks(blocks, result = {})
      blocks.each do |block|
        case block["type"]
        when "section"
          collect_blanks(block["blocks"], result)
        when "code_link", "step_trace"
          collect_blanks([block["code"]], result)
        when "text", "code", "table"
          block.fetch("blanks", []).each do |blank|
            id = blank["id"]
            label = blank["label"]
            result[id] = if result.key?(id) && result[id] != label
                           nil
                         else
                           label
                         end
          end
        end
      end
      result
    end
  end
end
