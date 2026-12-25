class PreexamMaterialsController < ApplicationController

  layout "preexam"

  before_action :load_question, only: [:show, :grade]
  before_action :prepare_question, only: [:show, :grade]

  rescue_from ActiveRecord::RecordNotFound do
    render plain: "教材が見つかりません。",
           status: :not_found
  end

  rescue_from Preexam::Grader::InvalidMaterial do |error|

    Rails.logger.warn(
      "Preexam material error: #{@question&.id} #{error.message}"
    )

    render plain: "この教材は現在利用できません。",
           status: :unprocessable_entity
  end

  # 教材一覧
  def index

    @materials = Question.published_preexam_materials
      .select(
        :id,
        :material_code,
        :material_series,
        :material_title,
        :material_difficulty
      )
      .order(:material_code)
      .group_by(&:material_series)

  end

  # 出題
  def show
    @responses = {}
  end

  # 採点
  def grade

    raw = params[:responses]

    @responses =
      if raw.is_a?(ActionController::Parameters)
        raw.to_unsafe_h
      else
        {}
      end

    @result = @grader.grade(@responses)

    prepare_explanation

    render :result

  rescue Preexam::Grader::InvalidResponse => error

    @error = error.message

    render :show, status: :unprocessable_entity

  end

  private

  def load_question

    @question = Question.published_preexam_materials
                        .find(params[:id])

    response.headers["Cache-Control"] = "no-store"

  end

  def prepare_question

    @grader = Preexam::Grader.new(@question)
    @grader.validate_material!

    @blanks = @question.response_spec["blanks"]

    @groups = @blanks.group_by do |blank|
      blank["answer_group_key"]
    end

    @choices_by_group = @question.choices.to_a.group_by(
      &:answer_group_key
    )

    @choices_by_group.each_value do |choices|
      choices.sort_by! { |choice| choice.option_key.to_i }
    end

    # P-5-01F: 実践力養成編のみ小問単位に表示する。
    # 分割できない既存データは従来の一括表示にフォールバック。
    if @question.material_series == "preexam_2027_practice"
      @practice_pages = Preexam::QuestionPages.build(
        @question.content_blocks, @blanks
      )
    end

  end

  def prepare_explanation

    @answer = @question.answer

    @explanation_document =
      Materials::ExplanationDocument.new(
        @answer.content_blocks
      )

    @explanation_valid =
      @explanation_document.valid?

    unless @explanation_valid

      Rails.logger.warn(
        "Preexam explanation error: #{@question.id} " \
        "#{@explanation_document.errors.inspect}"
      )

    end

    @correct_blanks_by_group_option =
      @result[:blank_results].group_by do |result|

        [
          result[:answer_group_key],
          result[:correct_option_key]
        ]

      end

  end
end