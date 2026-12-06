# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Reviews', type: :request do
  let(:user) do
    User.create!(name: 'Api User', email: 'api@example.com', password: 'password', password_confirmation: 'password')
  end
  let(:headers) { { 'Authorization' => "Bearer #{user.generate_token_for(:api_access)}" } }

  def create_user_phrase(owner, content, review_stage:, next_review_date:)
    owner.user_phrases.create!(
      phrase: Phrase.create!(content: content),
      review_stage: review_stage,
      next_review_date: next_review_date
    )
  end

  describe 'GET /api/v1/reviews' do
    it "lists only today's reviews of the current user" do
      due = create_user_phrase(user, 'look forward to', review_stage: 1, next_review_date: Date.current)
      create_user_phrase(user, 'get used to', review_stage: 0, next_review_date: Date.current + 1.day)

      get '/api/v1/reviews', headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      reviews = response.parsed_body['reviews']
      expect(reviews.pluck('id')).to eq([due.id])
      expect(reviews.first['phrase']).to eq('look forward to')
    end

    it "returns today's review phrases for writing practice" do
      create_user_phrase(user, 'look forward to', review_stage: 1, next_review_date: Date.current)
      create_user_phrase(user, 'get used to', review_stage: 0, next_review_date: Date.current + 1.day)

      get '/api/v1/reviews', headers: headers, as: :json

      expect(response.parsed_body['practice_phrases']).to eq(['look forward to'])
    end
  end

  describe 'POST /api/v1/reviews/:id/complete' do
    let(:user_phrase) { create_user_phrase(user, 'look forward to', review_stage: 1, next_review_date: Date.current) }

    it 'moves up one stage when the answer is correct' do
      post "/api/v1/reviews/#{user_phrase.id}/complete", params: { correct: true }, headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      user_phrase.reload
      expect(user_phrase.review_stage).to eq(2)
      expect(user_phrase.next_review_date).to eq(Date.current + 7.days)
      expect(user_phrase.review_completed).to be(true)
    end

    it 'moves down one stage when the answer is incorrect' do
      post "/api/v1/reviews/#{user_phrase.id}/complete", params: { correct: false }, headers: headers, as: :json

      expect(response).to have_http_status(:ok)
      expect(user_phrase.reload.review_stage).to eq(0)
    end

    it 'returns 422 when correct is missing' do
      post "/api/v1/reviews/#{user_phrase.id}/complete", params: {}, headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when the phrase is not due today' do
      future = create_user_phrase(user, 'get used to', review_stage: 0, next_review_date: Date.current + 1.day)

      post "/api/v1/reviews/#{future.id}/complete", params: { correct: true }, headers: headers, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(future.reload.review_stage).to eq(0)
    end

    it "returns 404 for another user's phrase" do
      other = User.create!(name: 'Other', email: 'other-api@example.com', password: 'password',
                           password_confirmation: 'password')
      others = create_user_phrase(other, 'secret phrase', review_stage: 0, next_review_date: Date.current)

      post "/api/v1/reviews/#{others.id}/complete", params: { correct: true }, headers: headers, as: :json

      expect(response).to have_http_status(:not_found)
    end
  end
end
