
module MaterialsHelper

  # 教材ブロックと表示ファイルの対応関係
  MATERIAL_BLOCK_PARTIALS = {
    "text" => "materials/blocks/text",
    "heading" => "materials/blocks/heading",
    "code" => "materials/blocks/code",
    "table" => "materials/blocks/table",
    "section" => "materials/blocks/section",
    "code_link" => "materials/blocks/code_link",
    "step_trace" => "materials/blocks/step_trace"

  }.freeze

    # 新方式と従来方式の教材表示を切り替える
  def render_material_or_legacy(data)

    if data.nil?
      return yield
    end

    render_material(data)

  end

  # 教材データを表示する
  def render_material(data)

    validator = Materials::Validator.new(data)

    unless validator.valid?
      return content_tag(
        :div,
        "教材データを表示できませんでした。",
        class: "material-render-error"
      )
    end

    render(
      partial: "materials/renderer",
      locals: { blocks: data["blocks"] }
    )

  end

  # 個別の教材ブロックを表示する
  def render_material_block(block)

    partial_path = MATERIAL_BLOCK_PARTIALS[block["type"]]

    unless partial_path
      return content_tag(
        :div,
        "未対応の教材ブロックです。",
        class: "material-render-error"
      )
    end

    render(
      partial: partial_path,
      locals: { block: block }
    )

  end

  # インライン装飾をHTMLに変換する
  def render_material_inline(content, format: "plain")

    formatted = Materials::InlineFormatter.format(
      content,
      format: format
    )

    formatted.html_safe

  end

  # 文章の改行・段落を処理する
  def render_material_text(
    content,
    format: "plain",
    blanks: []
  )

    text = content.to_s.gsub(/\r\n?/, "\n")

    paragraphs = text.split(/\n{2,}/)

    rendered_paragraphs = paragraphs.map do |paragraph|

      lines = paragraph.split("\n", -1)

      rendered_lines = lines.map do |line|

        render_material_with_blanks(
          line,
          blanks: blanks,
          format: format
        )

      end

      content_tag(
        :p,
        safe_join(rendered_lines, tag.br)
      )

    end

    safe_join(rendered_paragraphs)

  end

  # プログラムコードの描画用データを生成する
  def format_material_code(block)
    Materials::CodeFormatter.new(block).format
  end

  # 文章・コード連動教材の部分強調データを生成する
  def format_material_code_link(block)

    Materials::CodeLinkFormatter.new(block).format

  end

  # 部分強調に対応したコード本文を表示する
  def render_material_code_link_segments(
    segments,
    blanks: []
  )

    rendered_segments = segments.map do |segment|

      if segment[:item_ids].empty?

        render_material_with_blanks(
          segment[:text],
          blanks: blanks
        )

      else

        content_tag(
          :span,
          render_material_inline(
            segment[:text],
            format: "plain"
          ),
          class: "material-code-link-segment",
          data: {
            code_link_segment: segment[:item_ids].join(" ")
          }
        )

      end

    end

    safe_join(rendered_segments)

  end

  # 表の描画用データを生成する
  def format_material_table(block)

    Materials::TableFormatter.new(block).format

  end

  # 空欄を表示する
  def render_material_blank(blank)

    render(
      partial: "materials/components/blank",
      locals: { blank: blank }
    ).strip.html_safe

  end

  # 描画用トークンをHTMLに変換する
  def render_material_tokens(
    tokens,
    format: "plain",
    line_breaks: false
  )

    rendered_tokens = tokens.map do |token|

      case token[:type]

      when "text"

        render_material_token_text(
          token[:content],
          format: format,
          line_breaks: line_breaks
        )

      when "blank"

        render_material_blank(token[:blank])

      else

        raise ArgumentError,
          "未対応のトークン形式です。"

      end

    end

    safe_join(rendered_tokens)

  end

  # 文字列トークンの装飾・改行を処理する
  def render_material_token_text(
    content,
    format: "plain",
    line_breaks: false
  )

    text = content.to_s

    unless line_breaks

      return render_material_inline(
        text,
        format: format
      )

    end

    text = text.gsub(/\r\n?/, "\n")

    lines = text.split("\n", -1)

    rendered_lines = lines.map do |line|

      render_material_inline(
        line,
        format: format
      )

    end

    safe_join(rendered_lines, tag.br)

  end

  # 空欄を含む通常の文字列を表示する
  def render_material_with_blanks(
    content,
    blanks: [],
    format: "plain"
  )

    formatter = Materials::BlankFormatter.new(blanks)

    tokens = formatter.tokenize(content)

    render_material_tokens(
      tokens,
      format: format,
      line_breaks: false
    )

  end

  # 表のセルの内容をHTMLに変換する
  def render_material_table_cell(
    cell,
    format: "plain"
  )

    render_material_tokens(
      cell.fetch(:tokens),
      format: format,
      line_breaks: true
    )

  end

end
