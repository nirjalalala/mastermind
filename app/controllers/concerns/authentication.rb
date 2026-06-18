module Authentication
  extend ActiveSupport::Concern

  included do
    # resume_session runs on EVERY request — silently loads Current.user from
    # the cookie if one exists, without redirecting if it doesn't.
    # require_authentication then redirects unauthenticated users on protected actions.
    #
    # Separating them is critical: allow_unauthenticated_access skips only the
    # redirect check. If resume_session lived inside require_authentication,
    # skipping it would leave Current.user nil even for signed-in users on
    # public actions — so e.g. game#create would never record the owner.
    before_action :resume_session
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
      Current.session.present?
    end

    def require_authentication
      Current.session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
        cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
