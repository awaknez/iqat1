module Materials
  class CodeFormatter
    def initialize(block)
      @block = block
      @lines = block.fetch("lines")
      @language = block.fetch("language", "plain")
      @line_numbers = block.fetch("line_numbers", true)
      @start_line = block.fetch("start_line", 1)
      @indent_size = block.fetch("indent_size", 4)

      default_indent_style =
        @language == "pseudocode" ? "scope" : "none"

      @indent_style = block.fetch(
        "indent_style",
        default_indent_style
      )
    end

    def format
      depths = calculate_indent_depths

      {
        language: @language,
        caption: @block["caption"],
        line_numbers: @line_numbers,
        indent_style: @indent_style,
        indent_size: @indent_size,
        number_width: calculate_number_width,
        lines: build_formatted_lines(depths)
      }
    end

    private

    def calculate_number_width
      last_line = @start_line + @lines.length - 1

      [2, last_line.to_s.length].max
    end

    def calculate_indent_depths
      return Array.new(@lines.length, 0) if @indent_style == "none"

      depths = @lines.map do |line|
        if line.strip.empty?
          nil
        else
          leading_spaces = line[/\A */].length

          leading_spaces / @indent_size
        end
      end

      fill_blank_line_depths(depths)
    end

    def fill_blank_line_depths(depths)
      depths.each_index do |index|
        next unless depths[index].nil?

        previous_depth = find_previous_depth(depths, index)
        next_depth = find_next_depth(depths, index)

        depths[index] = [
          previous_depth,
          next_depth
        ].min
      end

      depths
    end

    def find_previous_depth(depths, index)
      (index - 1).downto(0) do |position|
        depth = depths[position]

        return depth unless depth.nil?
      end

      0
    end

    def find_next_depth(depths, index)
      ((index + 1)...depths.length).each do |position|
        depth = depths[position]

        return depth unless depth.nil?
      end

      0
    end

    def build_formatted_lines(depths)
      @lines.each_with_index.map do |line, index|
        depth = depths[index]
        next_depth = depths[index + 1] || 0

        {
          number: @start_line + index,
          number_label: format_line_number(index),
          text: extract_line_text(line),
          original_text: line,
          indent_depth: depth,
          blank: line.strip.empty?,
          guides: build_guides(depth, next_depth)
        }
      end
    end

    def format_line_number(index)
      return nil unless @line_numbers

      number = @start_line + index

      number.to_s.rjust(
        calculate_number_width,
        "0"
      )
    end

    def extract_line_text(line)
      return line if @indent_style == "none"

      line.sub(/\A */, "")
    end

    def build_guides(depth, next_depth)
      case @indent_style
      when "scope"
        build_scope_guides(depth, next_depth)
      when "guide"
        Array.new(depth, "guide")
      else
        []
      end
    end

    def build_scope_guides(depth, next_depth)
      (1..depth).map do |level|
        if next_depth >= level
          "vertical"
        else
          "end"
        end
      end
    end
  end
end