import Foundation
import SwiftData

/// Eine Sichtung, gespeichert mit Feldnamen nach Darwin Core (https://dwc.tdwg.org/terms/).
/// Ausnahmen, weil die Namen in Swift/SwiftData heikel sind: `reich` = kingdom, `stamm` = phylum,
/// `klasse` = class, `ordnung` = order, `familie` = family, `gattung` = genus.
/// Spielwerte (Erfahrungspunkte usw.) stehen getrennt am Ende und werden nie exportiert.
@Model
final class Sichtung {
    // Darwin Core
    @Attribute(.unique) var occurrenceID: String
    var basisOfRecord: String
    var eventDate: Date
    var decimalLatitude: Double?
    var decimalLongitude: Double?
    var geodeticDatum: String
    var coordinateUncertaintyInMeters: Double?
    var countryCode: String?
    var scientificName: String
    var vernacularName: String
    var taxonRank: String
    var reich: String
    var stamm: String?
    var klasse: String?
    var ordnung: String?
    var familie: String?
    var gattung: String?
    var identificationRemarks: String
    var identificationVerificationStatus: String
    var individualCount: Int
    var lifeStage: String?
    var sex: String?
    var associatedMedia: String?
    var license: String
    var occurrenceRemarks: String
    /// Zusatzfelder aus dem Feldnotizbuch (Werkstatt). Gehen als Darwin-Core-Felder mit in den Export.
    var habitat: String?
    var behavior: String?
    var eventRemarks: String?

    // Spiel
    /// Bewertung des Belegfotos, 1 bis 3 Sterne (siehe `Fotobewertung`).
    var fotoSterne: Int?
    /// Methode der Erhebung, zu der dieser Fund gehört (Darwin Core `samplingProtocol`).
    var samplingProtocol: String? = nil
    /// Kennung des Erhebungsdurchgangs (Darwin Core `eventID`), siehe `Erhebungslauf`.
    var eventID: String? = nil
    /// Kennung des Einzeltiers (Darwin Core `organismID`), siehe `Individuum`.
    var organismID: String? = nil
    /// Kennung eines Sondermoments (siehe `Sondermoment`), falls einer gezogen wurde.
    var sondermoment: String?
    var erfahrungspunkte: Int
    var ausAppKamera: Bool
    var istHaustierOderZoo: Bool
    var exportiert: Bool

    init(taxon: Taxon,
         eventDate: Date,
         breite: Double?,
         laenge: Double?,
         genauigkeit: Double?,
         bestimmungsweg: String,
         anzahl: Int,
         foto: String?,
         notiz: String,
         erfahrungspunkte: Int,
         ausAppKamera: Bool,
         istHaustierOderZoo: Bool,
         occurrenceID: String = "urn:uuid:" + UUID().uuidString.lowercased()) {
        self.occurrenceID = occurrenceID
        self.basisOfRecord = "HumanObservation"
        self.eventDate = eventDate
        self.decimalLatitude = breite
        self.decimalLongitude = laenge
        self.geodeticDatum = "WGS84"
        self.coordinateUncertaintyInMeters = genauigkeit
        self.countryCode = nil
        self.scientificName = taxon.wissenschaftlich
        self.vernacularName = taxon.deutsch
        self.taxonRank = taxon.rang.rawValue
        self.reich = taxon.reich
        self.stamm = taxon.stamm
        self.klasse = taxon.klasse
        self.ordnung = taxon.ordnung
        self.familie = taxon.familie
        self.gattung = taxon.gattung
        self.identificationRemarks = bestimmungsweg
        self.identificationVerificationStatus = "unverified"
        self.individualCount = anzahl
        self.lifeStage = nil
        self.sex = nil
        self.associatedMedia = foto
        self.license = "CC-BY-4.0"
        self.occurrenceRemarks = notiz
        self.habitat = nil
        self.behavior = nil
        self.eventRemarks = nil
        self.fotoSterne = nil
        self.samplingProtocol = nil
        self.eventID = nil
        self.organismID = nil
        self.sondermoment = nil
        self.erfahrungspunkte = erfahrungspunkte
        self.ausAppKamera = ausAppKamera
        self.istHaustierOderZoo = istHaustierOderZoo
        self.exportiert = false
    }

    var rang: Rang { Rang(rawValue: taxonRank) ?? .reich }

    var hatOrt: Bool { decimalLatitude != nil && decimalLongitude != nil }

    /// Alle Darwin-Core-Felder als Liste (für die Anzeige und später für den Export).
    var darwinCore: [(String, String)] {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        iso.timeZone = .current
        func s(_ d: Double?) -> String { d.map { String(format: "%.6f", $0) } ?? "" }
        return [
            ("occurrenceID", occurrenceID),
            ("basisOfRecord", basisOfRecord),
            ("eventDate", iso.string(from: eventDate)),
            ("decimalLatitude", s(decimalLatitude)),
            ("decimalLongitude", s(decimalLongitude)),
            ("geodeticDatum", geodeticDatum),
            ("coordinateUncertaintyInMeters", coordinateUncertaintyInMeters.map { String(Int($0.rounded())) } ?? ""),
            ("countryCode", countryCode ?? ""),
            ("scientificName", scientificName),
            ("vernacularName", vernacularName),
            ("taxonRank", taxonRank),
            ("kingdom", reich),
            ("phylum", stamm ?? ""),
            ("class", klasse ?? ""),
            ("order", ordnung ?? ""),
            ("family", familie ?? ""),
            ("genus", gattung ?? ""),
            ("identificationRemarks", identificationRemarks),
            ("identificationVerificationStatus", identificationVerificationStatus),
            ("individualCount", String(individualCount)),
            ("associatedMedia", associatedMedia ?? ""),
            ("license", license),
            ("occurrenceRemarks", occurrenceRemarks),
            ("habitat", habitat ?? ""),
            ("behavior", behavior ?? ""),
            ("eventRemarks", eventRemarks ?? ""),
            ("eventID", eventID ?? ""),
            ("samplingProtocol", samplingProtocol ?? ""),
            ("organismID", organismID ?? ""),
        ]
    }
}
