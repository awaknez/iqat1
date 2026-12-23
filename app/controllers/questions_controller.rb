class QuestionsController < ApplicationController
  before_action :renderHTML, only: [:index, :ask, :next_question, :retry, :print]

  def index
  end


  def choose
    reset_session
    @genres = Genre.all
    @levels = Level.all
    @preexam_available = Question
      .published_preexam_materials
      .exists?
    # MySQLなら以下
    # @question = Question.legacy_materials.where(level_id: 1).order("RAND()").first
    # PostageSQLなら以下
    @question = Question.legacy_materials
                    .joins(:answer)
                    .where(level_id: 1)
                    .order("RANDOM()")
                    .first

    @answer = @question&.answer

    # 基礎問題の問題数を取得（すでに実装済み）
    @question_count_array = Question.calcQuestionsCounts

    # 実践問題の問題数（level_id == 4）を取得
    @practice_question_count_array = Question.legacy_materials.where(level_id: 4).group(:genre_id).count

  # その後、ビューに@question_count_arrayと@practice_question_count_arrayを渡す
  end


  def ask
			initialize_session

      # 注意画面から「問題を始める」を押した場合
        if params[:practice_start] == 'true'

          # シンキングタイムを利用するか保存
          session[:thinking_time_enabled] =
            params[:thinking_time] == 'use'

          # 最初に選択したジャンルなどを復元
          original_params = session[:practice_params] || {}

          original_params.each do |key, value|
            params[key] = value unless ["controller", "action"].include?(key)
          end

          # 注意画面は表示済み
          session[:practice_notice_seen] = true

          # 一時保存した情報を削除
          session.delete(:practice_params)
        end


        # 応用問題を初めて開始するときだけ注意画面を表示
        if params[:mode] == 'practice' &&
          !session[:practice_notice_seen]

          # 選択したジャンルなどを一時保存
          session[:practice_params] = params.to_unsafe_h

          # 注意画面に表示する問題数を取得
          genre_ids = Genre.select_genre(session, params)

          @practice_question_count =
            Question.legacy_materials.where(
              genre_id: genre_ids,
              level_id: 4
            ).count

          render :before_practice
          return
        end


      # ここから下は従来の処理

			genre_ids = Genre.select_genre(session, params)
			level_ids = Level.select_level(session, params)

      # 実践問題（modeがpracticeの場合）の場合はlevel_idを4で固定
      if params[:mode] == 'practice'
        # 実践問題用にlevel_idを4に固定してセッションに保存
        session[:selected_genre_ids] = genre_ids
        session[:selected_level_ids] = [4]  # 実践問題なのでlevel_idは4
        # 実践問題のみを出題（出題数を格納）
        @question_nums = Question.legacy_materials.where(genre_id: genre_ids, level_id: 4).count
        session[:question_nums] << @question_nums
        # MySQLの場合
        # @question = Question.legacy_materials.where(genre_id: genre_ids, level_id: 4).order("RAND()").first
        # PostageSQLなら以下
        @question = Question.legacy_materials.where(genre_id: genre_ids, level_id: 4).order("RANDOM()").first
      else
        # 基礎問題の場合は選択されたlevel_idsをセッションに保存
        session[:selected_genre_ids] = genre_ids
        session[:selected_level_ids] = level_ids  # 選択されたlevel_idsを保存
        # 基礎問題の処理（出題数を格納）
        @question_nums = Question.legacy_materials.where(genre_id: genre_ids, level_id: level_ids).count
        session[:question_nums] << @question_nums
        # MySQLの場合
        # @question = Question.legacy_materials.where(genre_id: genre_ids, level_id: level_ids).order("RAND()").first
        # PostageSQLなら以下
        @question = Question.legacy_materials.where(genre_id: genre_ids, level_id: level_ids).order("RANDOM()").first
      end

      if @question.present?
        # session[:asked_question_ids]に取得したインスタンスの問題idを格納する。
        if !session[:asked_question_ids].include?(@question.id)
          session[:asked_question_ids] << @question.id
        end

        #取得した問題インスタンスに付随する選択肢を取得する。
        # @choices = @question.choices.includes(:question).order("RAND()") #questionとアソシエーション関係なので（）の中にはカラム名ではなく関係のあるモデル名にする「_id」は不要
        # PostageSQLなら以下

        prepare_current_question

      else
        redirect_to root_path, alert: "出題できる問題がありません。"
      end
  end


  # def check
  #   # 選択された値の正誤を判定
  #   choice = Choice.find(params[:choice_id])
  #   # q_idを読み取って、当該レコードを取得する
  #   question = Question.find(params[:question_id])
  #   # 現時点で本番環境のDBのis_answerカラムがint型のため、choice.is_answer＝＝1をつけている。booleanで設定できれば変更する。
  #   if choice.is_answer == 1
  #     result = true
  #     # 正答したら、問題番号を正答数計上セッションに追加する
  #     session[:correct_answers] << question.id
  #   else
  #     result = false
  #     # 誤答の場合、問題番号を不正解セッションに追加する
  #     session[:incorrect_answers] << question.id
  #   end
  #   # 正誤判定の結果をJSON形式で返す
  #   render json: { result: result }
  # end

  def check

    question_id = params[:question_id].to_s
    choice_id = params[:choice_id].to_s

    # 現在出題している問題か確認する
    unless session[:current_question_id].present? &&
           question_id == session[:current_question_id].to_s

      return render json: {
        message: "現在の出題情報と一致しません。"
      }, status: :unprocessable_entity

    end

    # 出題時の選択肢IDを取得
    current_choice_ids =
      Array(session[:current_choice_ids])

    valid_choice_ids =
      current_choice_ids.map(&:to_s)

    unless choice_id == "0" ||
           valid_choice_ids.include?(choice_id)

      return render json: {
        message: "無効な選択肢です。"
      }, status: :unprocessable_entity

    end

    # すでに解答済みか確認
    previous_answer = session[:current_answer]

    if previous_answer.present? &&
       previous_answer["choice_id"].to_s != choice_id

      return render json: {
        message: "この問題はすでに解答済みです。"
      }, status: :conflict

    end

    # 現在の問題を取得
    question = Question.legacy_materials.find_by(
      id: session[:current_question_id]
    )

    unless question

      return render json: {
        message: "問題が見つかりません。"
      }, status: :not_found

    end

    # 出題時の選択肢をまとめて取得
    choices_by_id = question.choices
      .where(id: current_choice_ids)
      .index_by { |choice| choice.id.to_s }

    # 出題時と同じ順番に並べる
    choices = valid_choice_ids.map do |id|
      choices_by_id[id]
    end

    if choices.empty? || choices.any?(&:nil?)

      return render json: {
        message: "出題時の選択肢を取得できませんでした。"
      }, status: :unprocessable_entity

    end

    # 正解・解説データを取得
    answer = Answer.find_by(question_id: question.id)

    unless answer

      return render json: {
        message: "正解・解説データが見つかりません。"
      }, status: :unprocessable_entity

    end

    # 正誤判定
    if previous_answer.present?

      # 通信失敗後の再送信など
      answer_status = previous_answer["status"]
      result = previous_answer["result"]

    elsif choice_id == "0"

      # 「解答を見る」
      answer_status = "revealed"
      result = nil

    else

      choice = choices_by_id[choice_id]

      unless choice

        return render json: {
          message: "選択肢が見つかりません。"
        }, status: :unprocessable_entity

      end

      result = [true, 1, "1"].include?(choice.is_answer)

      answer_status = result ? "correct" : "incorrect"

    end

    # 解説パーシャルをHTMLに変換
    explanation_html = render_to_string(
      partial: "questions/explanation",
      formats: [:html],
      locals: {
        question: question,
        answer: answer,
        choices: choices
      }
    )

    # 初回解答の場合のみ成績を更新
    unless previous_answer.present?

      case answer_status

      when "correct"

        session[:correct_answers] ||= []
        session[:correct_answers] << question.id
        session[:correct_answers].uniq!

      when "incorrect"

        session[:incorrect_answers] ||= []
        session[:incorrect_answers] << question.id
        session[:incorrect_answers].uniq!

      end

      session[:current_answer] = {
        "choice_id" => choice_id,
        "status" => answer_status,
        "result" => result
      }

    end

    # 正誤判定と解説HTMLをまとめて返す
    render json: {
      status: answer_status,
      result: result,
      explanation_html: explanation_html
    }

  end


  def next_question
      session = request.session
			@question = Question.selectQuestion(session)
      #   session[:asked_question_ids]に取得したインスタンスの問題idを追加格納する。
      if @question.present?
          session[:asked_question_ids] << @question.id
          # @choices = @question.choices.includes(:question).order("RAND()") #questionとアソシエーション関係なので（）の中にはカラム名ではなく関係のあるモデル名にする「_id」は不要
          # PostageSQL
          prepare_current_question

          if session[:question_nums].present?
            @question_nums = session[:question_nums]
          end

          # -1は出題数を調整するため
          @asked_question_count = count_asked_question
          @correct_counts = count_correct_counts

          # to_fは浮動小数（float）への変換

          @correct_rate = Question.calcCorrectRate(@asked_question_count, @correct_counts)          # 呼び出すビューファイルはaskアクションのビューファイル
          render :ask
      else
          redirect_to score_questions_path
      end

  end

  def score
    #出題数を取得 セッション配列の1つ目の要素として格納されている値を取得するため[0]を使う
    @question_nums = session[:question_nums][0]
    # 正解数を取得
    @correct_counts = session[:correct_answers].length

    if @question_nums == 0
      render html: '<script>alert("おめでとうございます。全問正解したためトップページに戻ります。");window.location.href = "/";</script>'.html_safe
    end
  end

  def retry
      # セッションを調節し、間違えた問題を取得する
      incorrect_question_ids =  adjustSession
      # 出題数を格納
      @question_nums = incorrect_question_ids.length
      session[:question_nums] << @question_nums
      # 不正解問題のidでレコードを取得する
      # @question = Question.legacy_materials.where(id: incorrect_question_ids).order("RAND()").first
      @question = Question.legacy_materials.where(id: incorrect_question_ids).order("RANDOM()").first
      if @question.present?
          # 不正解問題のidを出題済みセッションに格納する
          session[:asked_question_ids] << @question.id
          #questionとアソシエーション関係なので（）の中にはカラム名ではなく関係のあるモデル名にする「_id」は不要
          # @choices = @question.choices.includes(:question).order("RAND()")
          prepare_current_question
          render :ask
      else
        redirect_to score_questions_path
      end
  end


  # ここから問題印刷用のアクション

  def print
      # 出題数をパラムスより取得する
      question_count = params[:question_count].to_i

			genre_ids = Genre.select_genre_forPrint(params)
			level_ids = Level.select_level_forPrint(params)

      # 選択された出題形式を読み取る
      question_order = params[:question_order].to_i
			@questions = Question.selectQuestionByOrder(question_order, genre_ids, level_ids, question_count)
      @style_id =  params[:style_id].to_i
  end


  def initialize_session
    # まずはセッション変数を取得する
    # next_questionメソッドで使うため
    # session[:asked_question_ids] ||= [] でセッションが未定義なら新しく作るという意味になる
    session[:asked_question_ids] ||= []
    session[:selected_genre_ids] ||= []
    # 正答数を計上するためのセッションを取得する
    session[:correct_answers]||= []
    # 難易度を格納するためのセッション
    session[:selected_level_ids] ||= []
    # 出題数を格納するためのセッション
    session[:question_nums] ||= []
    # 間違えた問題を格納するためのセッション
    session[:incorrect_answers] ||= []
    # next_action用のセッション
    # session[:question_range]||= []

  end

  def adjustSession
    # いくつかのセッションをリセットする
    session[:asked_question_ids] = []
    # 出題数を格納するためのセッション
    session[:question_nums] = []
    # 不正解問題のidを取得する
    incorrect_question_ids = session[:incorrect_answers]
    session[:correct_answers] = []
    session[:incorrect_answers] = []
    if session[:question_range].present?
      session[:question_range] = []
    else
      session[:question_range]||= []
    end
    session[:question_range] << incorrect_question_ids
    return incorrect_question_ids
  end

  private

  # 現在の出題情報を準備する
  def prepare_current_question

    @choices = @question.choices.order("RANDOM()").to_a

    # 現在出題している問題のID
    session[:current_question_id] = @question.id

    # 出題時の選択肢の並び順
    session[:current_choice_ids] = @choices.map(&:id)

    # 現在の問題の解答状態を初期化
    session.delete(:current_answer)

  end

  # HTTPメソッドがpostであれば呼び出し元へ戻る（そのまま呼ばれたアクションの挙動へ移る）。GETメソッドであればルートへ戻るようにする。
  def renderHTML
    if request.post?
      return
    else
      render html: '<script>alert("選択内容が解除されトップページに戻ります。");window.location.href = "/";</script>'.html_safe
    end
  end

  def count_asked_question
    return (session[:asked_question_ids].length - 1)
  end

  def count_correct_counts
    return session[:correct_answers].length
  end

end
