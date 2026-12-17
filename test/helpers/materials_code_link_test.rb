require "test_helper"

class MaterialsCodeLinkTest < ActionView::TestCase

  include MaterialsHelper

  def setup
    @block = {
      "type" => "code_link",
      "title" => "文章とコードの対応",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Data = [10, 20, 30]",
          "Sum = 0",
          "Sum = Sum + Data[0]"
        ]
      },
      "items" => [
        {
          "id" => "prepare",
          "label" => "配列を用意する",
          "targets" => [
            { "line" => 1 }
          ],
          "explanation" => "配列に値を格納する。"
        },
        {
          "id" => "calculate",
          "label" => "合計に加える",
          "targets" => [
            {
              "line" => 3,
              "text" => "Data[0]"
            }
          ],
          "explanation" => "配列の要素を加える。"
        }
      ],
      "initial_item" => "prepare"
    }
  end

  def test_render_code_link
    fragment = render_fragment

    assert_equal 1,
      fragment.css("[data-material-code-link]").length

    assert_equal 2,
      fragment.css("[data-code-link-item]").length

    assert_equal 3,
      fragment.css(".material-code-line").length
  end

  def test_title
    fragment = render_fragment

    assert_equal "文章とコードの対応",
      fragment.at_css(
        ".material-code-link-title"
      ).text.strip
  end

  def test_without_title
    @block.delete("title")

    fragment = render_fragment

    assert_empty fragment.css(
      ".material-code-link-title"
    )
  end

  def test_initial_item
    fragment = render_fragment

    root = fragment.at_css(
      "[data-material-code-link]"
    )

    assert_equal "prepare",
      root["data-initial-item"]

    active = root.at_css(
      ".material-code-link-item.is-active"
    )

    assert_equal "prepare",
      active["data-code-link-item"]

    assert_equal "true",
      active["aria-pressed"]
  end

  def test_explicit_second_initial_item
    @block["initial_item"] = "calculate"

    fragment = render_fragment

    active = fragment.at_css(
      ".material-code-link-item.is-active"
    )

    assert_equal "calculate",
      active["data-code-link-item"]
  end

  def test_default_initial_item
    @block.delete("initial_item")

    fragment = render_fragment

    active = fragment.at_css(
      ".material-code-link-item.is-active"
    )

    assert_equal "prepare",
      active["data-code-link-item"]
  end

  def test_target_data
    fragment = render_fragment

    button = fragment.at_css(
      '[data-code-link-item="calculate"]'
    )

    targets = JSON.parse(
      button["data-code-link-targets"]
    )

    assert_equal [
      {
        "line" => 3,
        "text" => "Data[0]"
      }
    ], targets
  end

  def test_explanation_visibility
    fragment = render_fragment

    visible = fragment.at_css(
      '[data-code-link-explanation="prepare"]'
    )

    hidden = fragment.at_css(
      '[data-code-link-explanation="calculate"]'
    )

    refute visible.key?("hidden")
    assert hidden.key?("hidden")
  end

  def test_buttons_are_not_submit_buttons
    fragment = render_fragment

    buttons = fragment.css(
      "[data-code-link-item]"
    )

    buttons.each do |button|
      assert_equal "button", button["type"]
      assert button.key?("disabled")
    end
  end

  def test_code_line_numbers
    fragment = render_fragment

    lines = fragment.css(
      ".material-code-line"
    )

    assert_equal ["1", "2", "3"],
      lines.map { |line| line["data-line-number"] }
  end

  def test_static_reference
    fragment = render_fragment

    reference = fragment.at_css(
      ".material-code-link-reference"
    )

    assert_equal 2,
      reference.css("li").length

    assert_includes reference.text,
      "配列を用意する"

    assert_includes reference.text,
      "合計に加える"

    assert_includes reference.text,
      "3行目「Data[0]」"
  end

  def test_multiple_instances
    document = {
      "version" => 1,
      "blocks" => [
        @block,
        @block.deep_dup
      ]
    }

    fragment = Nokogiri::HTML.fragment(
      render_material(document)
    )

    assert_equal 2,
      fragment.css("[data-material-code-link]").length

    fragment.css("[data-material-code-link]").each do |root|

      assert_equal 1,
        root.css(".material-code-link-item.is-active").length

    end
  end

  def test_nested_inside_section
    document = {
      "version" => 1,
      "blocks" => [
        {
          "type" => "section",
          "title" => "原則②",
          "blocks" => [@block]
        }
      ]
    }

    fragment = Nokogiri::HTML.fragment(
      render_material(document)
    )

    assert_equal 1,
      fragment.css(
        ".material-section [data-material-code-link]"
      ).length
  end

  def test_html_is_escaped
    @block["title"] = "<script>alert(1)</script>"

    @block["items"][0]["label"] =
      '<img src=x onerror="alert(1)">'

    @block["items"][0]["explanation"] =
      "<script>alert(2)</script>"

    fragment = render_fragment

    assert_empty fragment.css("script")
    assert_empty fragment.css("img")

    assert_includes fragment.text,
      "<script>alert(1)</script>"
  end

  def test_invalid_document
    @block["initial_item"] = "unknown"

    fragment = render_fragment

    assert_equal 1,
      fragment.css(".material-render-error").length

    assert_empty fragment.css(
      "[data-material-code-link]"
    )
  end

  def test_partial_highlight_segment
    fragment = render_fragment

    segment = fragment.at_css(
      '[data-code-link-segment="calculate"]'
    )

    assert segment

    assert_equal "Data[0]", segment.text
  end

  def test_partial_highlight_preserves_code
    fragment = render_fragment

    line = fragment.at_css(
      '[data-line-number="3"] .material-code-text'
    )

    assert_equal "Sum = Sum + Data[0]",
      line.text
  end

  def test_partial_highlight_second_occurrence
    @block["items"][1]["targets"] = [
      {
        "line" => 3,
        "text" => "Sum",
        "occurrence" => 2
      }
    ]

    fragment = render_fragment

    line = fragment.at_css(
      '[data-line-number="3"] .material-code-text'
    )

    segment = line.at_css(
      '[data-code-link-segment="calculate"]'
    )

    assert_equal "Sum", segment.text

    assert_equal "Sum = ",
      segment.previous_sibling.text
  end

  def test_partial_highlight_with_blank
    @block["code"]["lines"][2] =
      "Sum = {{blank:A}} + Data[0]"

    @block["code"]["blanks"] = [
      {
        "id" => "A",
        "label" => "ア",
        "size" => "medium"
      }
    ]

    fragment = render_fragment

    assert_equal 1,
      fragment.css(".material-blank").length

    assert_equal "Data[0]",
      fragment.at_css(
        '[data-code-link-segment="calculate"]'
      ).text
  end

  def test_partial_highlight_escapes_html
    @block["code"]["lines"][2] =
      "<script>alert(1)</script>"

    @block["items"][1]["targets"] = [
      {
        "line" => 3,
        "text" => "<script>"
      }
    ]

    fragment = render_fragment

    assert_empty fragment.css("script")

    assert_equal "<script>",
      fragment.at_css(
        '[data-code-link-segment="calculate"]'
      ).text
  end

  private

  def render_fragment
    document = {
      "version" => 1,
      "blocks" => [@block]
    }

    Nokogiri::HTML.fragment(
      render_material(document)
    )
  end

end