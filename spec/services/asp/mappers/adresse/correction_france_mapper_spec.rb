# frozen_string_literal: true

require "rails_helper"

describe ASP::Mappers::Adresse::CorrectionFranceMapper do
  subject(:mapper) { described_class.new(payment_request) }

  let(:payment_request) { create(:asp_payment_request) }
  let(:student) { payment_request.student }
  let(:rnvp_data) do
    {
      "id" => 0,
      "ligne2" => "",
      "ligne3" => "Apt 12",
      "ligne4" => "1 LES MORTURES",
      "ligne5" => "",
      "codePostal" => "25390",
      "localite" => "FOURNETS LUISANS",
      "codeInsee" => "25288",
      "idVoie" => "00398234",
      "idHexaposteL5L6" => "457",
      "voieNum" => "1",
      "voieBis" => "BIS",
      "voieBisFormeLongue" => "BIS",
      "voieType" => "RUE",
      "voieDen" => "LES MORTURES",
      "motDirecteur" => "MORTURES",
      "cedex" => "non",
      "propositions" => [],
      "codesRetour" => [{ "code" => "*000", "message" => "Adresse sans modification fondamentale." }],
      "statut" => "V",
      "litigeMineur" => false,
      "identique" => false,
      "donneesVides" => false
    }
  end

  before { Rails.cache.write([ASP::RnvpEnricher::CACHE_KEY_PREFIX, student.id], rnvp_data) }

  describe "#numerovoie" do
    it { expect(mapper.numerovoie).to eq "1" }

    context "when voieNum is blank" do
      let(:rnvp_data) { super().merge("voieNum" => "") }

      it { expect(mapper.numerovoie).to be_nil }
    end
  end

  describe "#libellevoie" do
    it { expect(mapper.libellevoie).to eq "LES MORTURES" }
  end

  describe "#codeextensionvoie" do
    it { expect(mapper.codeextensionvoie).to eq "B" }

    context "when voieBis is blank" do
      let(:rnvp_data) { super().merge("voieBis" => "") }

      it { expect(mapper.codeextensionvoie).to be_nil }
    end

    context "when voieBis is not in EXTENSION_CODE_ABBREVIATIONS_MAP" do
      let(:rnvp_data) { super().merge("voieBis" => "E") }

      it { expect(mapper.codeextensionvoie).to be_nil }
    end
  end

  describe "#codetypevoie" do
    it { expect(mapper.codetypevoie).to eq "RUE" }

    context "when voieType is blank" do
      let(:rnvp_data) { super().merge("voieType" => "") }

      it { expect(mapper.codetypevoie).to be_nil }
    end

    context "when voieType exceeds 4 characters" do
      let(:rnvp_data) { super().merge("voieType" => "AVENUE") }

      it "abbreviates to fit within 4 characters without stripping vowels" do
        expect(mapper.codetypevoie).to eq "AV"
      end
    end

    context "when voieType cannot be abbreviated within 4 characters" do
      let(:rnvp_data) { super().merge("voieType" => "BOUCLE") }

      it { expect(mapper.codetypevoie).to be_nil }
    end

    context "when voieType cannot be abbreviated within 4 characters in any casing" do
      let(:rnvp_data) { super().merge("voieType" => "Boucle") }

      it { expect(mapper.codetypevoie).to be_nil }
    end
  end

  describe "#cpltdistribution" do
    it { expect(mapper.cpltdistribution).to eq "Apt 12" }

    context "when ligne3 exceeds the ASP length limit" do
      let(:rnvp_data) { super().merge("ligne3" => "APPARTEMENT 123 BATIMENT DU GENERAL LECLERC") }

      it "abbreviates the complement" do
        expect(mapper.cpltdistribution).to eq "APP 123 BAT DU GAL LECLERC"
      end
    end

    context "when ligne3 is blank" do
      let(:rnvp_data) { super().merge("ligne3" => "") }

      it { expect(mapper.cpltdistribution).to be_nil }
    end

    context "when voieBis is not in EXTENSION_CODE_ABBREVIATIONS_MAP" do
      let(:rnvp_data) { super().merge("voieBis" => "E") }

      it { expect(mapper.cpltdistribution).to eq "E Apt 12" }

      context "when the complement exceeds the ASP length limit" do
        let(:rnvp_data) { super().merge("ligne3" => "APPARTEMENT 123 BATIMENT DU GENERAL LECLERC") }

        it "preserves the extension when abbreviating the complement" do
          expect(mapper.cpltdistribution).to eq "E APP 123 BAT DU GAL LECLERC"
        end
      end
    end

    context "when voieType cannot be abbreviated within 4 characters" do
      let(:rnvp_data) do
        super().merge("voieNum" => "15", "voieType" => "BOUCLE", "voieDen" => "DES PRES DE SAINT PIERRE")
      end

      it "uses the full address line and drops ligne3 to stay within the 38-char limit" do
        expect(mapper.cpltdistribution).to eq "15 BOUCLE DES PRES DE SAINT PIERRE"
      end

      context "when the full address exceeds the ASP length limit" do
        let(:rnvp_data) { super().merge("voieDen" => "DU COMMANDANT CHARLES DE GAULLE") }

        it "abbreviates the full address line" do
          expect(mapper.cpltdistribution).to eq "15 BOUCLE DU CDT CHARLES DE GAULLE"
        end
      end
    end

    context "when voieBis is unmapped and voieType cannot be abbreviated within 4 characters" do
      let(:rnvp_data) do
        super().merge("voieBis" => "A", "voieNum" => "15", "voieType" => "BOUCLE",
                      "voieDen" => "DES PRES DE SAINT PIERRE")
      end

      it "uses only the unsupported voie address, ignoring voieBis fallback" do
        expect(mapper.cpltdistribution).to eq "15 BOUCLE DES PRES DE SAINT PIERRE"
      end
    end
  end

  describe "#codepostalcedex" do
    it { expect(mapper.codepostalcedex).to eq "25390" }
  end

  describe "#codecominsee" do
    before do
      allow(InseeExceptionCodes).to receive(:transform_insee_code).and_return :value
    end

    it { expect(mapper.codecominsee).to eq :value }

    it "passes the RNVP insee code to the transformer" do
      mapper.codecominsee
      expect(InseeExceptionCodes).to have_received(:transform_insee_code).with("25288")
    end

    context "when RNVP does not return a codeInsee" do
      let(:rnvp_data) { super().merge("codeInsee" => nil) }

      it "falls back to the student stored insee code" do
        mapper.codecominsee
        expect(InseeExceptionCodes).to have_received(:transform_insee_code).with(student.address_city_insee_code)
      end
    end
  end
end
