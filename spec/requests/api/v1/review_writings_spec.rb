# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::ReviewWritings', type: :request do
  let(:user) do
    User.create!(name: 'Api User', email: 'api@example.com', password: 'password', password_confirmation: 'password')
  end
  let(:headers) { { 'Authorization' => "Bearer #{user.generate_token_for(:api_access)}" } }
  let(:params) { { review_writing: { content: 'I look forward to the trip.' } } }

  def create_user_phrase(owner, content, next_review_date:)
    owner.user_phrases.create!(
      phrase: Phrase.create!(content: content),
      review_stage: 0,
      next_review_date: next_review_date
    )
  end

  describe 'POST /api/v1/review_writings' do
    it 'returns 401 without a token' do
      post '/api/v1/review_writings', params: params, as: :json

      expect(response).to have_http_status(:unauthorized)
    end

    context "when the user has today's review phrases" do
      before do
        create_user_phrase(user, 'look forward to', next_review_date: Date.current)
        create_user_phrase(user, 'get used to', next_review_date: Date.current - 1.day)
        create_user_phrase(user, 'not yet', next_review_date: Date.current + 1.day)
        other = User.create!(name: 'Other', email: 'other-writing@example.com', password: 'password',
                             password_confirmation: 'password')
        create_user_phrase(other, 'secret phrase', next_review_date: Date.current)
      end

      it "saves the writing and corrects it with today's review phrases only" do
        service = instance_double(GeminiCorrectionService, call: true)
        allow(GeminiCorrectionService).to receive(:new).and_return(service)

        expect do
          post '/api/v1/review_writings', params: params, headers: headers, as: :json
        end.to change(user.diaries, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(response.parsed_body['diary']['content']).to eq('I look forward to the trip.')
        expect(response.parsed_body['correction_failed']).to be(false)
        expect(GeminiCorrectionService).to have_received(:new)
          .with(Diary.last, practice_phrases: contain_exactly('look forward to', 'get used to'))
      end

      it 'saves the writing and sets correction_failed when the AI correction fails' do
        service = instance_double(GeminiCorrectionService, call: false)
        allow(GeminiCorrectionService).to receive(:new).and_return(service)

        expect do
          post '/api/v1/review_writings', params: params, headers: headers, as: :json
        end.to change(Diary, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(response.parsed_body['correction_failed']).to be(true)
      end

      it 'returns 422 when the content is blank' do
        expect do
          post '/api/v1/review_writings', params: { review_writing: { content: '' } }, headers: headers, as: :json
        end.not_to change(Diary, :count)

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body['errors']).to be_present
      end
    end

    it 'returns 422 when the user has no review phrases today' do
      create_user_phrase(user, 'not yet', next_review_date: Date.current + 1.day)

      expect do
        post '/api/v1/review_writings', params: params, headers: headers, as: :json
      end.not_to change(Diary, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body['errors']).to eq(['今日の復習フレーズがありません'])
    end
  end
end
