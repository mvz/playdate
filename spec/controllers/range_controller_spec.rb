# frozen_string_literal: true

require "rails_helper"

RSpec.describe RangeController, type: :controller do
  include ActiveSupport::Testing::TimeHelpers

  fixtures :players

  render_views

  it "authorization for new" do
    get :new, params: {}
    expect(response).to redirect_to new_player_session_path
  end

  it "authorization for create" do
    post :create, params: {}
    expect(response).to redirect_to new_player_session_path
  end

  it "new" do
    sign_in players(:matijs)
    oldcount = Playdate.count
    get :new, params: {}
    aggregate_failures do
      expect(response).to be_successful
      expect(response).to render_template "new"
      expect(response.body).to have_css "form"
      expect(oldcount).to eq Playdate.count
      expect(response.body).to have_css "h1", text: "Speeldagen toevoegen"
    end
  end

  describe "#create" do
    before do
      sign_in players(:matijs)
    end

    it "redirects to the main controller" do
      post :create, params: {}
      expect(response).to redirect_to controller: "main", action: "index"
    end

    it "fills up to the end of the current month if more than one week is left" do
      travel_to Date.new(2022, 10, 16) do
        startdate = Time.zone.today + 1
        enddate = startdate.end_of_month

        aggregate_failures do
          expect { post :create, params: {} }
            .to change(Playdate, :count).by 4
          startdate.upto(enddate) do |day|
            if MainHelper::CANDIDATE_WEEKDAYS.include?(day.wday)
              expect(Playdate.find_by(day:)).not_to be_nil
            else
              expect(Playdate.find_by(day:)).to be_nil
            end
          end
        end
      end
    end

    it "fills up to the end of next month if current month is already filled" do
      travel_to Date.new(2022, 10, 16) do
        Playdate.make_new_range(1, PlaydatesController::DAY_SATURDAY)

        startdate = Time.zone.today + 1
        enddate = startdate.next_month.end_of_month

        aggregate_failures do
          expect { post :create, params: {} }
            .to change(Playdate, :count).by 10
          startdate.upto(enddate) do |day|
            if MainHelper::CANDIDATE_WEEKDAYS.include?(day.wday)
              expect(Playdate.find_by(day:)).not_to be_nil
            else
              expect(Playdate.find_by(day:)).to be_nil
            end
          end
        end
      end
    end

    it "fills up to the end of next month if less than one week is left" do
      travel_to Date.new(2022, 10, 25) do
        startdate = Time.zone.today + 1
        enddate = startdate.next_month.end_of_month

        aggregate_failures do
          expect { post :create, params: {} }
            .to change(Playdate, :count).by 10
          startdate.upto(enddate) do |day|
            if MainHelper::CANDIDATE_WEEKDAYS.include?(day.wday)
              expect(Playdate.find_by(day:)).not_to be_nil
            else
              expect(Playdate.find_by(day:)).to be_nil
            end
          end
        end
      end
    end
  end
end
