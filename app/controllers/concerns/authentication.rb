module Authentication
  extend ActiveSupport::Concern

  SESSION_LIFETIME = 30.days

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      Session.find_by(id: cookies.signed[:session_id], created_at: SESSION_LIFETIME.ago..) if cookies.signed[:session_id]
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.fullpath
      redirect_to new_session_path
    end

    def after_authentication_url
      target = session.delete(:return_to_after_authenticating).to_s
      # Only allow local paths: a stored absolute URL could be an open redirect.
      return root_url unless target.start_with?("/") && !target.start_with?("//")

      target
    end

    # remember: true keeps the cookie after the browser is closed, but only for a limited time
    def start_new_session_for(user, remember: false)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
        cookie = { value: session.id, httponly: true, same_site: :lax, secure: request.ssl? }
        if remember
          cookies.signed[:session_id] = cookie.merge(expires: SESSION_LIFETIME.from_now)
        else
          cookies.signed[:session_id] = cookie
        end
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
