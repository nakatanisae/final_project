# frozen_string_literal: true

module Api
  module V1
    # 復習フレーズを使った作文の API。
    # 文章を日記として保存し、今日の復習フレーズを自然に使えているかを AI に添削してもらう。
    class ReviewWritingsController < BaseController
      def create
        phrases = practice_phrases
        return render_error('今日の復習フレーズがありません') if phrases.empty?

        writing = current_user.diaries.build(writing_params)

        if writing.save
          corrected = GeminiCorrectionService.new(writing, practice_phrases: phrases).call
          render json: { diary: diary_json(writing), correction_failed: !corrected }, status: :created
        else
          render_error(*writing.errors.full_messages)
        end
      end

      private

      def writing_params
        params.expect(review_writing: [:content])
      end

      # 復習フレーズは React から受け取らず、Rails 側で決める（今日の対象ではないフレーズを送られないようにするため）
      def practice_phrases
        current_user.user_phrases.due_for_review.with_phrase.map { |user_phrase| user_phrase.phrase.content }
      end

      def render_error(*messages)
        render json: { errors: messages }, status: :unprocessable_content
      end
    end
  end
end
