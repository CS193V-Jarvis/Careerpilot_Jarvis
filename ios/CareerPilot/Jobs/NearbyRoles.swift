import CoreLocation
import SwiftUI

// "Near me" for open roles: type a city or ZIP and pick how far you'd go. The "Where" filter on
// Open student roles then shows roles within that distance (plus remote roles).
//
// Privacy: the server sends every role's map points, and the distance is worked out here on the
// phone. Your city is never sent to the team's server. To turn the city into a map point,
// the app asks Apple's map service (the same one the Maps app uses), once, when you type it.

struct Coordinate: Hashable {
    let latitude: Double
    let longitude: Double
}

/// The place you typed, and how far from it you'd go.
struct NearPlace: Codable, Equatable {
    var name: String
    var latitude: Double
    var longitude: Double
    /// How far you'd go. (Optional only so older saves still load; nil means 25.)
    var miles: Int?

    static let distances = [10, 25, 50, 100]

    /// Miles to a point, as the crow flies.
    func miles(to point: Coordinate) -> Double {
        let earthMiles = 3958.8
        let lat1 = latitude * .pi / 180, lat2 = point.latitude * .pi / 180
        let dLat = lat2 - lat1, dLon = (point.longitude - longitude) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthMiles * asin(min(1, sqrt(a)))
    }

}

extension JobPosting {
    /// Miles to the closest city it lists, or nil when it lists none we could place.
    func milesAway(from place: NearPlace) -> Double? {
        places.map { place.miles(to: $0) }.min()
    }

    /// "12 mi away", "Remote", or nil.
    func distanceText(from place: NearPlace?) -> String? {
        guard let place else { return nil }
        if let miles = milesAway(from: place) {
            return miles < 1 ? "Under 1 mi away" : "\(Int(miles.rounded())) mi away"
        }
        return isRemote ? "Remote" : nil
    }
}

// MARK: - Choosing your place

/// Type a city or ZIP, check what it found, and pick a distance.
struct NearPlaceSheet: View {
    let initial: NearPlace?
    let onSave: (NearPlace?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var found: NearPlace?
    @State private var miles: Int? = 25
    @State private var searching = false
    @State private var problem: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("City or ZIP, like Palo Alto or 94305", text: $text)
                            .textContentType(.addressCityAndState)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .onSubmit { Task { await search() } }
                        if searching {
                            ProgressView()
                        } else {
                            Button("Find") { Task { await search() } }
                                .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                    if let found {
                        Label(found.name, systemImage: "mappin.and.ellipse")
                            .foregroundStyle(Theme.kept)
                    } else if let problem {
                        Text(problem)
                            .foregroundStyle(Theme.ink2)
                    }
                } header: {
                    Text("Where do you want to work?")
                } footer: {
                    Text("Your city stays on your phone. It’s only used to work out how far each role is.")
                }

                if found != nil {
                    Section("How far would you go?") {
                        Picker("Distance", selection: $miles) {
                            ForEach(NearPlace.distances, id: \.self) { value in
                                Text("\(value) mi").tag(Optional(value))
                            }
                        }
                        .pickerStyle(.segmented)
                        Text("Remote roles are always included.")
                            .font(.footnote)
                            .foregroundStyle(Theme.ink2)
                    }
                }

                if initial != nil {
                    Section {
                        Button("Stop using a location", role: .destructive) {
                            onSave(nil)
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle("Roles near you")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if var place = found {
                            place.miles = miles
                            onSave(place)
                        }
                        dismiss()
                    }
                    .disabled(found == nil)
                }
            }
            .onAppear {
                guard let initial, found == nil else { return }
                found = initial
                miles = initial.miles ?? 25
                text = initial.name
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func search() async {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return }
        searching = true
        problem = nil
        defer { searching = false }
        do {
            let marks = try await CLGeocoder().geocodeAddressString(query)
            guard let mark = marks.first, let location = mark.location else {
                found = nil
                problem = "Couldn’t find that place. Try a city and state, like “Austin, TX”, or a ZIP code."
                return
            }
            let city = mark.locality ?? mark.subAdministrativeArea ?? mark.name ?? query
            let name = [city, mark.administrativeArea].compactMap { $0 }.joined(separator: ", ")
            found = NearPlace(name: name, latitude: location.coordinate.latitude,
                              longitude: location.coordinate.longitude, miles: miles)
            if mark.isoCountryCode != nil && mark.isoCountryCode != "US" {
                problem = "Distances work for US roles only, so roles abroad won’t show as near."
            }
        } catch {
            found = nil
            problem = "Couldn’t find that place. Check the spelling and your connection, then try again."
        }
    }
}
