# frozen_string_literal: true

require "./mock/apis/factories/api_student"

module WebmockHelpers
  DEFAULT_TOKEN = JSON.generate({ access_token: "foobar", token_type: "Bearer" })
  def mock_sygne_token(payload = DEFAULT_TOKEN)
    WebMock.stub_request(:post, ENV.fetch("APLYPRO_SYGNE_TOKEN_URL"))
           .with(
             body: { "grant_type" => "client_credentials" },
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
               "Content-Type" => "application/x-www-form-urlencoded",
               "X-omogen-api-key" => ENV.fetch("APLYPRO_OMOGEN_SYGNE_API_KEY_HEADER", nil)
             }.compact_blank
           )
           .to_return(status: 200, body: payload, headers: { "Content-Type" => "application/json" })
  end

  def mock_sygne_student_endpoint_with(ine, payload)
    WebMock.stub_request(:get, %r{#{ENV.fetch('APLYPRO_SYGNE_URL')}eleves/#{ine}})
           .with(
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
               "Authorization" => "Bearer foobar",
               "User-Agent" => /Rack::OAuth2::AccessToken::Bearer \([\d.]+\)/
             }
           )
           .to_return(status: 200, body: payload, headers: { "Content-Type" => "application/json" })
  end

  def mock_sygne_student_schoolings_endpoint(ine, payload)
    url = StudentsApi::Sygne::Api.student_schoolings_endpoint(ine: ine)

    WebMock.stub_request(:get, /#{url}/)
           .with(
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
               "Authorization" => "Bearer foobar",
               "User-Agent" => /Rack::OAuth2::AccessToken::Bearer \([\d.]+\)/
             }
           )
           .to_return(status: 200, body: payload, headers: { "Content-Type" => "application/json" })
  end

  def mock_sygne_students_endpoint(uai, payload, school_year = SchoolYear.current.start_year)
    url = StudentsApi::Sygne::Api.establishment_students_endpoint(uai: uai, start_year: school_year)

    WebMock.stub_request(:get, url)
           .with(
             query: { "annee-scolaire" => school_year },
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
               "Authorization" => "Bearer foobar",
               "User-Agent" => /Rack::OAuth2::AccessToken::Bearer \([\d.]+\)/
             }
           )
           .to_return(status: 200, body: payload, headers: { "Content-Type" => "application/json" })
  end

  def mock_fregata_students_with(uai, payload)
    url = StudentsApi::Fregata::Api.establishment_students_endpoint(uai: uai, start_year: SchoolYear.current.start_year)

    WebMock.stub_request(:get, url)
           .with(
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3"
             }
           )
           .to_return(status: 200, body: payload, headers: { "Content-Type" => "application/json" })
  end

  def mock_data_gouv_calendar_api
    WebMock.stub_request(:get, %r{#{ENV.fetch('APLYPRO_DATA_EDUCATION_URL')}/fr-en-calendrier-scolaire/records})
           .with(
             headers: {
               "Accept" => "*/*",
               "Accept-Encoding" => "gzip;q=1.0,deflate;q=0.6,identity;q=0.3",
               "User-Agent" => /Faraday v\d+\.\d+\.\d+/
             }
           )
           .to_return(status: 200, body: '{"results": []}', headers: { "Content-Type" => "application/json" })
  end
end
