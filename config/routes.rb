Rails.application.routes.draw do
  # get 'contacts/new'
  # get 'contacts/create'
  root to: 'questions#choose'
  resources :questions, only: [ :index] do
    collection do
      get 'choose'
      get 'ask'
      post 'ask'
      get 'next_question'
      post 'next_question'
      post 'check'
      get 'print'
      post 'print'
      get 'score'
      get 'retry'
      post 'retry'
    end
  end

    # 共通テスト直前対策
  resources :preexam_materials, only: [:index, :show] do
    post :grade, on: :member
  end

  # お問い合わせページへのアクセス
  get '/contacts', to: 'contacts#new'
  # お問い合わせ内容の送信
  post '/contacts', to: 'contacts#create'
  # 利用規約・プライバシーポリシーページへのアクセス
  get '/policy', to: 'contacts#policy'
  # 使い方ページへのアクセス
  get '/howtouse', to: 'contacts#howtouse'

  # リンク集ページへのアクセス
  get '/links', to: 'contacts#links'

    # 教材表示の確認用ページ（開発環境限定）
  if Rails.env.development?
    get '/material_preview',
        to: 'material_previews#show'
  end
end
