# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Phrases', type: :request do
  let(:user) do
    User.create!(name: 'Api User', email: 'api@example.com', password: 'password', password_confirmation: 'password')
  end
  let(:headers) { { 'Authorization' => "Bearer #{user.generate_token_for(:api_access)}" } }

  describe 'POST /api/v1/phrases' do
    it 'saves phrases without blanks and duplicates, and schedules reviews' do
      post '/api/v1/phrases', params: { phrase_contents: ['look forward to', ' ', 'look forward to', 'get used to'] },
                              headers: headers, as: :json

      expect(response).to have_http_status(:created)
      contents = response.parsed_body['phrases'].pluck('content')
      expect(contents).to eq(['look forward to', 'get used to'])
      expect(user.user_phrases.count).to eq(2)
    end

    it 'saves at most 3 phrases' do
      post '/api/v1/phrases', params: { phrase_contents: %w[one two three four] }, headers: headers, as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body['phrases'].size).to eq(3)
    end

    it 'returns 422 when no phrase is left' do
      post '/api/v1/phrases', params: { phrase_contents: ['', ' '] }, headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['errors']).to eq(['保存するフレーズを選択してください'])
    end
  end
end
