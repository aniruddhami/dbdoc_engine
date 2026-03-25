# app/controllers/concerns/internationalization.rb
module DbdocEngine::Concerns::Internationalization
  extend ActiveSupport::Concern

  included do
    before_action :set_locale
  end

  private

  def set_locale
    # Find the locale from params, session, cookie, or default
    I18n.locale = find_locale

    # Store locale in session and cookie
    session[:locale] = I18n.locale
    cookies.signed[:user_locale] = {
      value: I18n.locale,
      expires: 2.weeks.from_now,
      httponly: false # Allow JavaScript access
    }

    # Set HTML lang attribute value
    @html_lang = I18n.locale
  end

  def find_locale
    locale_from_params ||
      locale_from_session ||
      locale_from_cookie ||
      I18n.default_locale
  end

  def locale_from_params
    locale = params[:locale]
    valid_locale?(locale) ? locale : nil
  end

  def locale_from_session
    locale = session[:locale]
    valid_locale?(locale) ? locale : nil
  end

  def locale_from_cookie
    locale = cookies.signed[:user_locale]
    valid_locale?(locale) ? locale : nil
  end

  def valid_locale?(locale)
    locale.present? && I18n.available_locales.map(&:to_s).include?(locale.to_s)
  end

  # Keep locale parameter in URLs
  def default_url_options
    { locale: I18n.locale }
  end
end
