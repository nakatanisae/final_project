# frozen_string_literal: true

module Api
  module V1
    # 復習 API。今日復習するフレーズの一覧と、正解・不正解の記録。
    class ReviewsController < BaseController
      before_action :set_user_phrase, only: :complete

      # reviews：まだ正解・不正解を記録していない、今日の復習フレーズ
      # practice_phrases：作文で使う、今日の復習フレーズ（Rails 版の画面と同じく due_for_review で決める）
      def index
        reset_stale_review_flags
        due_phrases = current_user.user_phrases.due_for_review.with_phrase.to_a
        render json: {
          reviews: due_phrases.reject(&:review_completed).map { |user_phrase| review_json(user_phrase) },
          practice_phrases: due_phrases.map { |user_phrase| user_phrase.phrase.content }
        }
      end

      def complete
        correct = ActiveModel::Type::Boolean.new.cast(params[:correct])
        return render_error('correct には true か false を指定してください') if correct.nil?
        return render_error('本日の復習対象ではありません') unless @user_phrase.due_for_review?

        ReviewResultService.new(user_phrase: @user_phrase, correct: correct).call
        render json: { review: review_json(@user_phrase) }
      end

      private

      def set_user_phrase
        @user_phrase = current_user.user_phrases.find_by(id: params[:id])
        render json: { errors: ['復習するフレーズが見つかりません'] }, status: :not_found unless @user_phrase
      end

      # 既存の ReviewsController と同じ処理。前回の復習で付いた「復習済み」の印を、次の復習日が来たら外す。
      def reset_stale_review_flags
        current_user.user_phrases.due_for_review.where(review_completed: true).find_each do |user_phrase|
          user_phrase.update!(review_completed: false)
        end
      end

      def review_json(user_phrase)
        {
          id: user_phrase.id,
          phrase: user_phrase.phrase.content,
          review_stage: user_phrase.review_stage,
          next_review_date: user_phrase.next_review_date
        }
      end

      def render_error(message)
        render json: { errors: [message] }, status: :unprocessable_content
      end
    end
  end
end
