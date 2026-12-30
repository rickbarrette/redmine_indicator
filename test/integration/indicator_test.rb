require File.expand_path('../test_helper', __dir__)

class IndicatorTest < Redmine::IntegrationTest
  NASTY = '</script><b>x'.freeze

  def setup
    Tracker.find(1).update_columns(name: NASTY)
    Issue.generate!(project_id: 1, tracker_id: 1, status_id: 1, assigned_to: User.find(2))
    log_user('jsmith', 'jsmith')
  end

  def test_every_my_page_block
    blocks = Dir[File.expand_path('../../app/views/my/blocks/_*.html.erb', __dir__)].map { |f| File.basename(f)[/_(.*)\.html/, 1] }
    assert_operator blocks.size, :>, 5
    blocks.each do |block|
      pref = User.find(2).pref
      pref.my_page_layout = { 'top' => [block] }
      pref.save!
      get '/my/page'
      assert_response :success, block
      assert_select "#block-#{block}", { count: 1 }, block
      assert_not_includes response.body, NASTY, block
    end
  end

  def test_every_project_block
    AVAILABLE_REPORTS.each do |report|
      project = Project.find(1)
      project.update_columns(indicator_left_top: [report], indicator_left_bottom: nil, indicator_right: nil)
      get '/projects/ecookbook'
      assert_response :success, report
      assert_select '#leftIndicatorTop h3', { minimum: 1 }, report
      assert_not_includes css_select('#leftIndicatorTop').to_s, '<b>x', report
    end
  end

  def test_tracker_names_are_escaped_in_the_chart
    Project.find(1).update_columns(indicator_right: ['issues_by_tracker'])
    get '/projects/ecookbook'
    assert_includes response.body, '\\u003c/script\\u003e\\u003cb\\u003ex'
  end

  def test_projects_without_blocks
    get '/projects/ecookbook'
    assert_response :success
    assert_select '#rightIndicator h3', 0
  end

  def test_choosing_a_projects_blocks
    put '/projects/ecookbook', params: { project: { indicator_right: ['', 'issues_summary'] } }
    assert_response :redirect
    assert_equal ['issues_summary'], Project.find(1).indicator_right.reject(&:blank?)
  end
end
