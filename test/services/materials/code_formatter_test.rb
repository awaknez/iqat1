require "minitest/autorun"
require_relative "../../../app/services/materials/code_formatter"

class MaterialsCodeFormatterTest < Minitest::Test
  def build_block(lines, options = {})
    {
      "type" => "code",
      "language" => "pseudocode",
      "lines" => lines
    }.merge(options)
  end

  def format_code(lines, options = {})
    block = build_block(lines, options)

    Materials::CodeFormatter.new(block).format
  end

  def test_basic_line_numbers
    result = format_code(["Count = 0", "Count = 1"])

    assert_equal [1, 2],
      result[:lines].map { |line| line[:number] }

    assert_equal ["01", "02"],
      result[:lines].map { |line| line[:number_label] }
  end

  def test_custom_start_line
    result = format_code(
      ["Count = 0", "Count = 1"],
      "start_line" => 10
    )

    assert_equal [10, 11],
      result[:lines].map { |line| line[:number] }
  end

  def test_line_numbers_can_be_disabled
    result = format_code(
      ["Count = 0"],
      "line_numbers" => false
    )

    assert_equal false, result[:line_numbers]
    assert_nil result[:lines][0][:number_label]
  end

  def test_number_width
    result = format_code(Array.new(120, "Count = 0"))

    assert_equal 3, result[:number_width]
    assert_equal "001", result[:lines][0][:number_label]
    assert_equal "120", result[:lines][119][:number_label]
  end

  def test_indent_depths
    result = format_code([
      "Count = 0",
      "    Count = Count + 1",
      "        Count = Count + 2"
    ])

    assert_equal [0, 1, 2],
      result[:lines].map { |line| line[:indent_depth] }
  end

  def test_custom_indent_size
    result = format_code(
      [
        "Count = 0",
        "  Count = Count + 1",
        "    Count = Count + 2"
      ],
      "indent_size" => 2
    )

    assert_equal [0, 1, 2],
      result[:lines].map { |line| line[:indent_depth] }
  end

  def test_scope_continues
    result = format_code([
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      "    Sum = Sum + i"
    ])

    assert_equal ["vertical"],
      result[:lines][1][:guides]
  end

  def test_scope_ends
    result = format_code([
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      "表示する(Count)"
    ])

    assert_equal ["end"],
      result[:lines][1][:guides]
  end

  def test_nested_scope
    result = format_code([
      "繰り返す:",
      "    もし i > 0 ならば:",
      "        Count = Count + 1",
      "    Sum = Sum + i"
    ])

    assert_equal ["vertical", "end"],
      result[:lines][2][:guides]

    assert_equal ["end"],
      result[:lines][3][:guides]
  end

  def test_multiple_scopes_end_together
    result = format_code([
      "繰り返す:",
      "    もし i > 0 ならば:",
      "        Count = Count + 1",
      "表示する(Count)"
    ])

    assert_equal ["end", "end"],
      result[:lines][2][:guides]
  end

  def test_blank_line_inside_scope
    result = format_code([
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      "",
      "    Sum = Sum + i",
      "表示する(Sum)"
    ])

    assert_equal true, result[:lines][2][:blank]
    assert_equal 1, result[:lines][2][:indent_depth]

    assert_equal ["vertical"],
      result[:lines][2][:guides]
  end

  def test_blank_line_between_scopes
    result = format_code([
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      "",
      "表示する(Count)"
    ])

    assert_equal 0, result[:lines][2][:indent_depth]
    assert_equal [], result[:lines][2][:guides]
  end

  def test_consecutive_blank_lines
    result = format_code([
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      "",
      "",
      "    Sum = Sum + i"
    ])

    assert_equal [0, 1, 1, 1, 1],
      result[:lines].map { |line| line[:indent_depth] }
  end

  def test_leading_and_trailing_blank_lines
    result = format_code([
      "",
      "もし i > 0 ならば:",
      "    Count = Count + 1",
      ""
    ])

    assert_equal [0, 0, 1, 0],
      result[:lines].map { |line| line[:indent_depth] }
  end

  def test_guide_style
    result = format_code(
      [
        "if i > 0:",
        "    if j > 0:",
        "        Count = Count + 1"
      ],
      "language" => "python",
      "indent_style" => "guide"
    )

    assert_equal ["guide", "guide"],
      result[:lines][2][:guides]
  end

  def test_none_style_preserves_indentation
    result = format_code(
      ["    Count = Count + 1"],
      "indent_style" => "none"
    )

    assert_equal "    Count = Count + 1",
      result[:lines][0][:text]

    assert_equal [], result[:lines][0][:guides]
  end

  def test_default_indent_styles
    pseudocode = format_code(["Count = 0"])

    python = format_code(
      ["Count = 0"],
      "language" => "python"
    )

    assert_equal "scope", pseudocode[:indent_style]
    assert_equal "none", python[:indent_style]
  end

  def test_original_text_is_preserved
    original = "    Count = Count + 1"

    result = format_code([original])

    assert_equal original,
      result[:lines][0][:original_text]

    assert_equal "Count = Count + 1",
      result[:lines][0][:text]
  end

  def test_operators_are_preserved
    code = "もし Data[i] < 10 and Data[i] != 0 ならば:"

    result = format_code([code])

    assert_equal code, result[:lines][0][:text]
  end

  def test_html_is_preserved_as_text
    code = "<script>alert('test')</script>"

    result = format_code(
      [code],
      "language" => "html"
    )

    assert_equal code, result[:lines][0][:text]
  end

  def test_caption_and_language
    result = format_code(
      ["Count = 0"],
      "caption" => "プログラム1"
    )

    assert_equal "プログラム1", result[:caption]
    assert_equal "pseudocode", result[:language]
  end
end