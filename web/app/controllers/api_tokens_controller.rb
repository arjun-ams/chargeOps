class ApiTokensController < ApplicationController
  def index
    authorize ApiToken
    load_tokens
  end

  # Shown straight away and not redirected, so the token is never stored in a cookie.
  def create
    authorize ApiToken
    @issued = ApiTokens::Issue.call(Current.user, name: params.expect(api_token: [ :name ])[:name])
    load_tokens

    flash.now[:alert] = @issued.record.errors.full_messages.to_sentence unless @issued.token
    render :index, status: (@issued.token ? :created : :unprocessable_content)
  end

  def destroy
    token = authorize ApiToken.find(params[:id])
    ApiTokens::Revoke.call(token, by: Current.user)

    redirect_to api_tokens_path, notice: "#{token.name} revoked.", status: :see_other
  end

  private

  def load_tokens
    @tokens = Current.user.api_tokens.order(id: :desc).to_a
  end
end
