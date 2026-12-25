require 'test_helper'

class ContactsControllerTest < ActionDispatch::IntegrationTest

  test "should get contact form" do
    get "/contacts"
    assert_response :success
  end

  test "should route contact submission" do
    route = Rails.application.routes.recognize_path(
      "/contacts",
      method: :post
    )

    assert_equal "contacts", route[:controller]
    assert_equal "create", route[:action]
  end

end