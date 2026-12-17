require 'spec_helper'

RSpec.describe GoogleServices do
  it "has a version number" do
    expect(GoogleServices::VERSION).not_to be nil
  end

  describe ".configure" do
    it "allows configuration" do
      GoogleServices.configure do |config|
        config.client_id = "test_client_id"
        config.client_secret = "test_client_secret"
      end

      expect(GoogleServices.configuration.client_id).to eq("test_client_id")
      expect(GoogleServices.configuration.client_secret).to eq("test_client_secret")
    end
  end

  describe "service initialization" do
    let(:credentials_hash) do
      {
        google_token: "token",
        google_refresh_token: "refresh_token",
        google_token_expires_at: Time.now + 3600
      }
    end

    let(:credentials_object) do
      double("User",
        google_token: "token",
        google_refresh_token: "refresh_token",
        google_token_expires_at: Time.now + 3600
      )
    end

    context "with hash credentials" do
      it "creates a calendar service" do
        calendar = GoogleServices.calendar(credentials_hash)
        expect(calendar).to be_a(GoogleServices::Calendar)
      end

      it "creates a docs service" do
        docs = GoogleServices.docs(credentials_hash)
        expect(docs).to be_a(GoogleServices::Docs)
      end

      it "creates a meet service" do
        meet = GoogleServices.meet(credentials_hash)
        expect(meet).to be_a(GoogleServices::Meet)
      end
    end

    context "with object credentials" do
      it "creates a calendar service" do
        calendar = GoogleServices.calendar(credentials_object)
        expect(calendar).to be_a(GoogleServices::Calendar)
      end

      it "creates a docs service" do
        docs = GoogleServices.docs(credentials_object)
        expect(docs).to be_a(GoogleServices::Docs)
      end

      it "creates a meet service" do
        meet = GoogleServices.meet(credentials_object)
        expect(meet).to be_a(GoogleServices::Meet)
      end
    end
  end

  describe "service calls" do
    let(:credentials) { { google_token: "token", google_refresh_token: "refresh", google_token_expires_at: Time.now + 3600 } }

    describe GoogleServices::Calendar do
      let(:calendar) { GoogleServices.calendar(credentials) }
      let(:service) { calendar.instance_variable_get(:@service) }
      let(:result) do
        Google::Apis::CalendarV3::Event.new(id: "e1", summary: "Standup",
          start: Google::Apis::CalendarV3::EventDateTime.new(date_time: Time.now),
          end: Google::Apis::CalendarV3::EventDateTime.new(date_time: Time.now + 3600))
      end

      before { allow(calendar).to receive(:user_credentials).and_return(nil) }

      it "sets a known event field" do
        reminders = Google::Apis::CalendarV3::Event::Reminders.new(use_default: false)
        expect(service).to receive(:insert_event) { |_id, event| expect(event.reminders).to eq(reminders); result }
        calendar.create_event(title: "Standup", start_time: Time.now, reminders: reminders)
      end

      it "refuses any other option" do
        expect(service).not_to receive(:insert_event)
        expect { calendar.create_event(title: "Standup", start_time: Time.now, id: "chosen", html_link: "x") }
          .to raise_error(ArgumentError, "Unknown event options: id, html_link")
      end
    end

    describe GoogleServices::Docs do
      let(:docs) { GoogleServices.docs(credentials) }
      let(:drive) { docs.instance_variable_get(:@drive_service) }
      let(:files) { Google::Apis::DriveV3::FileList.new(files: [Google::Apis::DriveV3::File.new(id: "f'1")]) }

      before { allow(docs).to receive(:user_credentials).and_return(nil) }

      it "escapes quotes and backslashes in Drive queries" do
        queries = []
        allow(drive).to receive(:list_files) { |q:, **| queries << q; files }
        docs.list_folder_contents("O'Brien \\ Co")
        expect(queries).to eq([
          "name='O\\'Brien \\\\ Co' and mimeType='application/vnd.google-apps.folder' and trashed=false",
          "'f\\'1' in parents and trashed=false"
        ])
      end
    end
  end
end
