import SwiftUI
import SwiftData
import CoreLocation

/// Screen 3: add a person - first name, auto-detected place (GPS via
/// CLGeocoder reverse geocoding), optional role tag, optional note, one-tap save.
struct AddPersonScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(LocationManager.self) private var location

    @State private var firstName = ""
    @State private var role: PersonRole = .barista
    @State private var note = ""
    @State private var detectedPlaceName = ""
    @State private var detectedAddress: String?
    @State private var detectedCoordinate: CLLocationCoordinate2D?
    @State private var isDetecting = false
    @State private var savedConfirmation = false

    private let geocoder = CLGeocoder()

    private var canSave: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty && detectedCoordinate != nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Who") {
                    TextField("First name", text: $firstName)
                        .textInputAutocapitalization(.words)
                }

                Section("Where they work") {
                    if isDetecting {
                        HStack { ProgressView(); Text("Detecting place...") }
                    } else if !detectedPlaceName.isEmpty {
                        Label {
                            VStack(alignment: .leading) {
                                Text(detectedPlaceName).font(.headline)
                                if let detectedAddress {
                                    Text(detectedAddress).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        } icon: {
                            Image(systemName: "mappin.circle.fill").foregroundStyle(.indigo)
                        }
                    } else {
                        Text("Tap detect to use your current GPS location.")
                            .foregroundStyle(.secondary)
                    }
                    Button("Detect current place", systemImage: "location.fill") {
                        detectPlace()
                    }
                }

                Section("Role") {
                    Picker("Role", selection: $role) {
                        ForEach(PersonRole.allCases) { r in
                            Label(r.label, systemImage: r.symbol).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Note (optional)") {
                    TextField("e.g. always recommends the pour over", text: $note, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section {
                    Button {
                        save()
                    } label: {
                        Label("Save person", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                            .fontWeight(.semibold)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canSave)
                }
            }
            .navigationTitle("Add Person")
            .onAppear { if detectedPlaceName.isEmpty { detectPlace() } }
            .alert("Saved", isPresented: $savedConfirmation) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("\(firstName) added at \(detectedPlaceName).")
            }
        }
    }

    private func detectPlace() {
        isDetecting = true
        // Use the live location if available, else the seeded demo coordinate so
        // the screen always produces a place on a fresh simulator.
        let coord = location.currentLocation?.coordinate
            ?? CLLocationCoordinate2D(latitude: SeedData.demoNearbyCoordinate.lat,
                                      longitude: SeedData.demoNearbyCoordinate.lng)
        detectedCoordinate = coord
        let loc = CLLocation(latitude: coord.latitude, longitude: coord.longitude)
        geocoder.reverseGeocodeLocation(loc) { placemarks, _ in
            isDetecting = false
            guard let p = placemarks?.first else {
                detectedPlaceName = "Current location"
                detectedAddress = String(format: "%.4f, %.4f", coord.latitude, coord.longitude)
                return
            }
            detectedPlaceName = p.name ?? p.areasOfInterest?.first ?? p.thoroughfare ?? "Current location"
            detectedAddress = [p.subThoroughfare, p.thoroughfare, p.locality]
                .compactMap { $0 }.joined(separator: " ")
        }
    }

    private func save() {
        guard let coord = detectedCoordinate else { return }
        let place = Place(
            name: detectedPlaceName.isEmpty ? "Current location" : detectedPlaceName,
            latitude: coord.latitude,
            longitude: coord.longitude,
            address: detectedAddress
        )
        let person = Person(
            firstName: firstName.trimmingCharacters(in: .whitespaces),
            role: role.rawValue,
            note: note.isEmpty ? nil : note,
            avatarColor: AvatarColor.random(),
            place: place
        )
        modelContext.insert(place)
        modelContext.insert(person)
        try? modelContext.save()
        location.refreshMonitoredRegions()
        savedConfirmation = true
        // Reset form for the next entry.
        firstName = ""
        note = ""
        role = .barista
    }
}
