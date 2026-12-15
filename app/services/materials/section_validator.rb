module Materials
  class SectionValidator

    MAX_TITLE_LENGTH = 200
    MAX_CHILD_BLOCKS = 100

    SUPPORTED_KEYS = %w[
      type
      title
      collapsible
      initially_open
      blocks
    ].freeze

    attr_reader :errors

    def initialize(block, path)
      @block = block
      @path = path
      @errors = []
    end

    def valid?
      @errors.clear

      validate_keys
      validate_title
      validate_display_options
      validate_blocks

      @errors.empty?
    end

    private

    # 未対応の設定項目を検出する
    def validate_keys
      unknown_keys = @block.keys - SUPPORTED_KEYS

      unknown_keys.each do |key|
        add_error(
          key,
          "未対応の設定項目です。"
        )
      end
    end

    # SECTIONのタイトルを検証する
    def validate_title
      title = @block["title"]

      unless title.is_a?(String) && !title.strip.empty?
        add_error(
          "title",
          "タイトルを文字列で指定してください。"
        )
        return
      end

      if title.length > MAX_TITLE_LENGTH
        add_error(
          "title",
          "タイトルが長すぎます。"
        )
      end

      if title.match?(/[\r\n\t]/)
        add_error(
          "title",
          "タイトルに改行やタブは使用できません。"
        )
      end
    end

    # 折りたたみ設定を検証する
    def validate_display_options
      collapsible = @block.fetch("collapsible", false)
      initially_open = @block.fetch("initially_open", false)

      unless [true, false].include?(collapsible)
        add_error(
          "collapsible",
          "trueまたはfalseを指定してください。"
        )
      end

      unless [true, false].include?(initially_open)
        add_error(
          "initially_open",
          "trueまたはfalseを指定してください。"
        )
      end

      if collapsible == false && initially_open == true
        add_error(
          "initially_open",
          "折りたたみ可能なSECTIONでのみ指定できます。"
        )
      end
    end

    # SECTION内のブロック構造を検証する
    def validate_blocks
      blocks = @block["blocks"]

      unless blocks.is_a?(Array) && !blocks.empty?
        add_error(
          "blocks",
          "1件以上のブロックを配列で指定してください。"
        )
        return
      end

      if blocks.length > MAX_CHILD_BLOCKS
        add_error(
          "blocks",
          "ブロック数が上限を超えています。"
        )
      end
    end

    def add_error(key, message)
      @errors << {
        path: "#{@path}.#{key}",
        message: message
      }
    end

  end
end