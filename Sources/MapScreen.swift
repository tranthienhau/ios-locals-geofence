import SwiftUI
import MapKit
import SwiftData

/// Screen 1: full-screen Apple Maps with a pin per saved place. Tapping a pin
/// presents a bottom sheet (.presentationDetents) listing the people there.
struct MapScreen: View {
    @Query private var places: [Place]
    @State private var position: MapCameraPosition = .automatic
    @State private var selectedPlace: Place?

    var body: some View {
        Map(position: $position) {
            ForEach(places) { place in
                Annotation(place.name, coordinate: place.coordinate) {
                    PlacePin(place: place)
                        .onTapGesture { selectedPlace = place }
                }
            }
            UserAnnotation()
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .ignoresSafeArea(edges: .top)
        .sheet(item: $selectedPlace) { place in
            PlacePeopleSheet(place: place)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            if !places.isEmpty {
                position = .region(regionThatFits(places))
            }
            // Screenshot helper: auto-present the bottom sheet for a place so the
            // pin -> people sheet can be captured deterministically.
            if ProcessInfo.processInfo.arguments.contains("-openSheet"),
               selectedPlace == nil {
                selectedPlace = places.min(by: { $0.name < $1.name }) ?? places.first
            }
        }
    }

    private func regionThatFits(_ places: [Place]) -> MKCoordinateRegion {
        let lats = places.map(\.latitude)
        let lngs = places.map(\.longitude)
        let center = CLLocationCoordinate2D(
            latitude: (lats.min()! + lats.max()!) / 2,
            longitude: (lngs.min()! + lngs.max()!) / 2
        )
        let span = MKCoordinateSpan(
            latitudeDelta: max(0.02, (lats.max()! - lats.min()!) * 1.6),
            longitudeDelta: max(0.02, (lngs.max()! - lngs.min()!) * 1.6)
        )
        return MKCoordinateRegion(center: center, span: span)
    }
}

private struct PlacePin: View {
    let place: Place

    var body: some View {
        VStack(spacing: 2) {
            ZStack {
                Circle()
                    .fill(.indigo)
                    .frame(width: 40, height: 40)
                    .shadow(radius: 3)
                Text("\(place.people.count)")
                    .font(.headline)
                    .foregroundStyle(.white)
            }
            Image(systemName: "arrowtriangle.down.fill")
                .font(.caption2)
                .foregroundStyle(.indigo)
                .offset(y: -4)
        }
    }
}

/// Bottom sheet listing the people at a tapped place.
private struct PlacePeopleSheet: View {
    let place: Place

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(place.people.sorted { $0.firstName < $1.firstName }) { person in
                        PersonRow(person: person, showPlace: false)
                    }
                } header: {
                    Label(place.address ?? "Saved place", systemImage: "mappin.and.ellipse")
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(place.name)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
