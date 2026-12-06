# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Sessions', type: :request do
  let!(:user) do
    User.create!(name: 'Api User', email: 'api@example.com', password: 'password', password_confirmation: 'password')
  end

  describe 'POST /api/v1/login' do
    it 'returns a valid token and the user when the password is correct' do
      post '/api/v1/login', params: { email: user.email, password: 'password' }, as: :json

      expect(response).to have_http_status(:ok)
      body = response.parsed_body
      expect(User.find_by_token_for(:api_access, body['token'])).to eq(user)
      expect(body['user']).to eq('id' => user.id, 'name' => 'Api User', 'email' => 'api@example.com')
    end

    it 'returns 401 when the password is wrong' do
      post '/api/v1/login', params: { email: user.email, password: 'wrong' }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body['error']).to eq('メールアドレスまたはパスワードが違います')
    end

    it 'returns 401 when the email does not exist' do
      post '/api/v1/login', params: { email: 'nobody@example.com', password: 'password' }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
