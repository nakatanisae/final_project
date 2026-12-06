# frozen_string_literal: true

module Api
  module V1
    # API 共通の親コントローラ。
    # Authorization: Bearer <token> ヘッダーのトークンから、ログイン中のユーザー（current_user）を決める。
    class BaseController < ActionController::API
      before_action :authenticate_user!

      private

      attr_reader :current_user

      def authenticate_user!
        token = bearer_token
        @current_user = User.find_by_token_for(:api_access, token) if token.present?
        render json: { error: 'ログインが必要です' }, status: :unauthorized unless current_user
      end

      # "Bearer abc123" から "abc123" の部分だけを取り出す（形式が違えば nil）
      def bearer_token
        request.authorization.to_s[/\ABearer (.+)\z/, 1]
      end

      # 日記の投稿 API と、復習フレーズを使った作文の API で、同じ形の JSON を返す
      def diary_json(diary)
        diary.slice(:id, :content, :corrected_text, :feedback, :suggested_phrases, :created_at)
      end
    end
  end
end
