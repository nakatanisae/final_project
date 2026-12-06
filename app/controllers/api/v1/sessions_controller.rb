# frozen_string_literal: true

module Api
  module V1
    # ログイン API。メールアドレスとパスワードが正しければ、トークンとユーザー情報を返す。
    class SessionsController < BaseController
      skip_before_action :authenticate_user!, only: :create

      def create
        user = User.find_by(email: params[:email])

        if user&.valid_password?(params[:password].to_s)
          render json: {
            token: user.generate_token_for(:api_access),
            user: { id: user.id, name: user.name, email: user.email }
          }
        else
          render json: { error: 'メールアドレスまたはパスワードが違います' }, status: :unauthorized
        end
      end
    end
  end
end
