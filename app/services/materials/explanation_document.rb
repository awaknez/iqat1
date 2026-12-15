require_relative "validator"

module Materials
  class ExplanationDocument

    LAYOUT = "four_principles".freeze

    SECTION_TITLES = {
      "section1" => "SECTION1｜正解・重要ポイント",
      "section2" => "SECTION2｜4原則に基づく解説",
      "section3" => "SECTION3｜選択肢ごとの解説",
      "section4" => "SECTION4｜この問題から学べること"
    }.freeze

    PRINCIPLE_TITLES = {
      "principle1" => "原則①：何を解決したいのかをつかむ",
      "principle2" => "原則②：「やろうとしていること」をコードから見つけよう",
      "principle3" => "原則③：図やトレース表を書こう",
      "principle4" => "原則④：「具体例」を「一般的な処理」に置き換える"
    }.freeze

    PRINCIPLE2_SUBTITLE =
      "～問題文を手掛かりに、処理を具体的に考える～".freeze

    SECTION_POSITIONS = {
      "section1" => 0,
      "section2" => 1,
      "section4" => 2
    }.freeze

    attr_reader :errors

    def initialize(data)
      @data = data
      @errors = []
    end

    # 従来の文字列による解説
    def legacy?
      @data.nil?
    end

    # 通常の教材ブロックによる解説
    def standard?
      @data.is_a?(Hash) &&
        !@data.key?("explanation_layout")
    end

    # 4原則に基づく解説
    def structured?
      @data.is_a?(Hash) &&
        @data["explanation_layout"] == LAYOUT
    end

    # 解説データの検証
    def valid?

      @errors.clear

      return true if legacy?

      unless @data.is_a?(Hash)
        add_error(
          "document",
          "解説データをオブジェクトで指定してください。"
        )
        return false
      end

      unless standard? || structured?
        add_error(
          "explanation_layout",
          "未対応の解説形式です。"
        )
        return false
      end

      validator = Materials::Validator.new(@data)

      unless validator.valid?
        @errors.concat(validator.errors)
        return false
      end

      validate_structure if structured?

      @errors.empty?

    end

    # 指定したSECTIONを教材データとして取り出す
    def section_document(section_id)

      position = SECTION_POSITIONS[section_id]

      return nil if position.nil?
      return nil unless structured?
      return nil unless valid?

      {
        "version" => @data["version"],
        "blocks" => [
          @data["blocks"][position]
        ]
      }

    end

    private

    # 4原則形式の解説構造を検証する
    def validate_structure

      blocks = @data["blocks"]

      unless blocks.length == 3
        add_error(
          "blocks",
          "SECTION1・SECTION2・SECTION4の3件を指定してください。"
        )
        return
      end

      SECTION_POSITIONS.each do |section_id, position|

        validate_section(
          blocks[position],
          "blocks[#{position}]",
          SECTION_TITLES.fetch(section_id),
          collapsible: section_id != "section1"
        )

      end

      section2 = blocks[1]

      if section2["type"] == "section"
        validate_principles(section2)
      end

    end

    # 各SECTIONの種類・名称・開閉設定を検証する
    def validate_section(block, path, title, collapsible:)

      unless block["type"] == "section"
        add_error(
          "#{path}.type",
          "SECTIONブロックを指定してください。"
        )
        return
      end

      unless block["title"] == title
        add_error(
          "#{path}.title",
          "指定されたSECTIONの名称と一致しません。"
        )
      end

      unless block.fetch("collapsible", false) == collapsible
        add_error(
          "#{path}.collapsible",
          "SECTIONの開閉設定が正しくありません。"
        )
      end

      if block.fetch("initially_open", false)
        add_error(
          "#{path}.initially_open",
          "このSECTIONは初期状態で閉じてください。"
        )
      end

    end

    # SECTION2に含まれる4原則を検証する
    def validate_principles(section2)

      principles = section2["blocks"]

      unless principles.length == 4
        add_error(
          "blocks[1].blocks",
          "原則①から原則④までの4件を指定してください。"
        )
        return
      end

      PRINCIPLE_TITLES.each_with_index do |entry, index|

        title = entry[1]
        principle = principles[index]
        path = "blocks[1].blocks[#{index}]"

        unless principle["type"] == "section"
          add_error(
            "#{path}.type",
            "原則の解説にはSECTIONブロックを指定してください。"
          )
          next
        end

        unless principle["title"] == title
          add_error(
            "#{path}.title",
            "原則の名称または順番が正しくありません。"
          )
        end

      end

    end

    def add_error(path, message)

      @errors << {
        path: path,
        message: message
      }

    end

  end
end
