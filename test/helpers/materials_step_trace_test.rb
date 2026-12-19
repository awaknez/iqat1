require "test_helper"
require "json"
require "nokogiri"

class MaterialsStepTraceTest < ActiveSupport::TestCase

  # 01. 教材の基本構造
  def test_basic_structure
    fragment = render_document(base_block)

    assert_equal 1,
      fragment.css("[data-material-step-trace]").length

    assert_equal "2つの変数の値を入れ替えよう",
      fragment.at_css(".material-step-trace-title").text.strip

    assert_equal 4,
      fragment.css(".material-step-trace-state").length

    assert_empty fragment.css(".material-render-error")
  end

  # 02. コードの行番号と部分強調
  def test_code_lines_and_segments
    fragment = render_document(base_block)

    lines = fragment.css(
      ".material-step-trace-code .material-code-line"
    )

    assert_equal 3, lines.length

    assert_equal %w[8 9 10],
      lines.map { |line| line["data-line-number"] }

    assert_equal "num1",
      lines[0].at_css(
        '[data-code-link-segment="step1"]'
      ).text
  end

  # 03. ステップの情報
  def test_step_information
    fragment = render_document(base_block)

    states = fragment.css(".material-step-trace-state")

    assert_equal %w[0 1 2 3],
      states.map { |state| state["data-step-index"] }

    assert_equal [],
      JSON.parse(states[0]["data-step-trace-targets"])

    assert_equal(
      [{"line" => 8, "text" => "num1"}],
      JSON.parse(states[1]["data-step-trace-targets"])
    )

    assert_equal 4,
      fragment.css(".material-step-trace-explanation").length
  end

  # 04. JavaScript無効時の初期HTML
  def test_static_initial_html
    fragment = render_document(base_block)

    root = fragment.at_css("[data-material-step-trace]")

    refute root.has_attribute?(
      "data-step-trace-initialized"
    )

    states = root.css(".material-step-trace-state")

    assert_equal 4, states.length

    states.each do |state|
      refute state.has_attribute?("hidden")
    end

    assert root.at_css(
      "[data-step-trace-controls][hidden]"
    )

    assert root.at_css(
      "[data-step-trace-progress][hidden]"
    )
  end

  # 05. 変数ボックスと代入先
  def test_variable_boxes
    fragment = render_document(base_block)

    assert_equal 4,
      fragment.css(".material-step-trace-diagram").length

    assert_equal 12,
      fragment.css(".material-step-trace-variable").length

    written = fragment.css(
      ".material-step-trace-variable--written"
    )

    assert_equal 3, written.length

    assert_equal %w[x num1 num2],
      written.map { |box| box["data-variable-id"] }

    assert_includes written.first.text, "代入先"
  end

  # 06. 矢印の方向
  def test_arrows
    fragment = render_document(base_block)

    arrows = fragment.css(".material-step-trace-arrow")

    assert_equal 3, arrows.length

    assert_equal(
      [
        ["num1", "x"],
        ["num2", "num1"],
        ["x", "num2"]
      ],
      arrows.map do |arrow|
        [
          arrow["data-arrow-from"],
          arrow["data-arrow-to"]
        ]
      end
    )

    assert_equal 3,
      fragment.css(".material-step-trace-arrow-caption").length
  end

  # 07. 操作ボタンと進捗バー
  def test_controls_and_progress
    fragment = render_document(base_block)

    buttons = fragment.css(
      "[data-step-trace-action]"
    )

    assert_equal 4, buttons.length

    assert_equal(
      %w[previous next reset last],
      buttons.map do |button|
        button["data-step-trace-action"]
      end
    )

    buttons.each do |button|
      assert_equal "button", button["type"]
      assert button.has_attribute?("disabled")
    end

    progress = fragment.at_css(
      "[data-step-trace-progress-bar]"
    )

    assert_equal "0", progress["value"]
    assert_equal "3", progress["max"]

    position = fragment.at_css(
      "[data-step-trace-position]"
    )

    assert_equal "STEP 0 / 3", position.text.strip
    assert_equal "polite", position["aria-live"]
  end

  # 08. トレース表のHTML
  def test_trace_table
    fragment = render_document(base_block)

    table = fragment.at_css("[data-step-trace-table]")

    assert table

    assert_equal(
      ["STEP", "実行行", "num1", "num2", "x"],
      table.css("thead th").map { |cell| cell.text.strip }
    )

    rows = table.css("tbody tr")

    assert_equal 4, rows.length

    assert_equal(
      [
        ["0", "—", "17", "32", "0"],
        ["1", "08", "17", "32", "17"],
        ["2", "09", "32", "32", "17"],
        ["3", "10", "32", "17", "17"]
      ],
      rows.map do |row|
        row.css("td").map { |cell| cell.text.strip }
      end
    )

    highlights = table.css(
      ".material-table-highlight--focus"
    )

    assert_equal 3, highlights.length

    assert_equal(
      [["1", "4"], ["2", "2"], ["3", "3"]],
      highlights.map do |cell|
        [
          cell["data-row-index"],
          cell["data-column-index"]
        ]
      end
    )
  end

  # 09. 表示方法別の補足文
  def test_trace_table_notes
    fragment = render_document(base_block)

    note = fragment.at_css(
      ".material-step-trace-table-note"
    )

    assert note

    screen = note.at_css(
      ".material-step-trace-note--screen"
    )

    interactive = note.at_css(
      ".material-step-trace-note--interactive"
    )

    print_note = note.at_css(
      ".material-step-trace-note--print"
    )

    assert screen
    assert interactive
    assert print_note

    refute_empty screen.text.strip
    refute_empty interactive.text.strip
    refute_empty print_note.text.strip
  end

  # 10. 表示設定を省略した場合
  def test_default_display_settings
    block = base_block
    block.delete("display")

    fragment = render_document(block)

    assert_equal 4,
      fragment.css(".material-step-trace-diagram").length

    assert_equal 3,
      fragment.css(".material-step-trace-arrow").length

    assert fragment.at_css("[data-step-trace-table]")
  end

  # 11. 矢印を非表示にする
  def test_hidden_arrows
    block = base_block
    block["display"]["arrows"] = false

    fragment = render_document(block)

    assert_equal 4,
      fragment.css(".material-step-trace-diagram").length

    assert_empty fragment.css(".material-step-trace-arrow")

    assert_empty fragment.css(
      ".material-step-trace-arrow-caption"
    )

    assert fragment.at_css("[data-step-trace-table]")
  end

  # 12. 変数ボックスを非表示にする
  def test_hidden_variables
    block = base_block

    block["display"]["variables"] = false
    block["display"]["arrows"] = false

    fragment = render_document(block)

    assert_empty fragment.css(
      ".material-step-trace-variable"
    )

    assert_empty fragment.css(
      ".material-step-trace-diagram"
    )

    assert_empty fragment.css(
      ".material-step-trace-arrow"
    )

    assert_equal 4,
      fragment.css(".material-step-trace-explanation").length

    assert fragment.at_css("[data-step-trace-table]")
  end

  # 13. トレース表を非表示にする
  def test_hidden_trace_table
    block = base_block
    block["display"]["trace_table"] = false

    fragment = render_document(block)

    assert_empty fragment.css("[data-step-trace-table]")

    assert_empty fragment.css(
      ".material-step-trace-table-note"
    )

    assert_equal 4,
      fragment.css(".material-step-trace-diagram").length
  end

  # 14. 複数教材の独立したHTML構造
  def test_multiple_step_trace_blocks
    first = base_block
    second = base_block

    second["title"] = "2つ目のステップ実行型教材"

    fragment = render_document(first, second)

    roots = fragment.css("[data-material-step-trace]")

    assert_equal 2, roots.length

    roots.each do |root|
      assert_equal 4,
        root.css(".material-step-trace-state").length

      assert_equal 4,
        root.css("[data-step-trace-action]").length

      assert_equal 1,
        root.css("[data-step-trace-table]").length
    end

    assert_equal "2つ目のステップ実行型教材",
      roots[1].at_css(
        ".material-step-trace-title"
      ).text.strip
  end

  # 15. 不正な表示設定
  def test_invalid_display_settings
    block = base_block

    block["display"]["variables"] = false
    block["display"]["arrows"] = true

    fragment = render_document(block)

    assert_equal 1,
      fragment.css(".material-render-error").length

    assert_empty fragment.css("[data-material-step-trace]")
  end

  # 16. HTMLのエスケープ
  def test_html_escaping
    block = base_block

    content = "<script>alert(1)</script>"

    block["title"] = content
    block["steps"][0]["explanation"] = content

    fragment = render_document(block)

    assert_empty fragment.css(".material-render-error")
    assert_empty fragment.css("script")

    assert_equal content,
      fragment.at_css(".material-step-trace-title").text.strip

    assert_includes(
      fragment.at_css(".material-step-trace-explanation").text,
      content
    )
  end

  private

  def base_block
    path = File.expand_path(
      "../fixtures/materials/PB07_SIM07B.json",
      __dir__
    )

    document = JSON.parse(
      File.read(path, encoding: "UTF-8")
    )

    document.fetch("blocks").find do |block|
      block["type"] == "step_trace"
    end
  end

  def render_document(*blocks)
    document = {
      "version" => 1,
      "blocks" => blocks
    }

    html = ApplicationController.new.view_context
                                .render_material(document)

    Nokogiri::HTML.fragment(html)
  end

end