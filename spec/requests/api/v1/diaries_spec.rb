# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Diaries', type: :request do
  let(:user) do
    User.create!(name: 'Api User', email: 'api@example.com', password: 'password', password_confirmation: 'password')
  end
  let(:headers) { { 'Authorization' => "Bearer #{user.generate_token_for(:api_access)}" } }

  describe 'POST /api/v1/diaries' do
    it 'returns 401 without a token' do
      post '/api/v1/diaries', params: { diary: { content: 'Hello' } }, as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body['error']).to eq('ログインが必要です')
    end

    it 'returns 401 with an invalid token' do
      post '/api/v1/diaries', params: { diary: { content: 'Hello' } },
                              headers: { 'Authorization' => 'Bearer invalid' }, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    it 'creates a diary and returns the correction result' do
      service = instance_double(GeminiCorrectionService, call: true)
      allow(GeminiCorrectionService).to receive(:new).and_return(service)

      expect do
        post '/api/v1/diaries', params: { diary: { content: 'Today was a good day.' } }, headers: headers, as: :json
      end.to change(Diary, :count).by(1)

      expect(response).to have_http_status(:created)
      body = response.parsed_body
      expect(body['diary']['content']).to eq('Today was a good day.')
      expect(body['correction_failed']).to be(false)
      expect(Diary.last.user).to eq(user)
    end

    it 'saves the diary and sets correction_failed when the AI correction fails' do
      service = instance_double(GeminiCorrectionService, call: false)
      allow(GeminiCorrectionService).to receive(:new).and_return(service)

      expect do
        post '/api/v1/diaries', params: { diary: { content: 'Today was a good day.' } }, headers: headers, as: :json
      end.to change(Diary, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(response.parsed_body['correction_failed']).to be(true)
    end

    it 'returns 422 when the content is blank' do
      expect do
        post '/api/v1/diaries', params: { diary: { content: '' } }, headers: headers, as: :json
      end.not_to change(Diary, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['errors']).to be_present
    end
  end
end
