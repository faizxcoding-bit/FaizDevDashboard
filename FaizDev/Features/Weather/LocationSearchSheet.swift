import SwiftUI

/// Location search and saved-locations picker for WeatherKit.
public struct LocationSearchSheet: View {
    @ObservedObject var weatherManager: WeatherServiceManager
    @ObservedObject var preferences: UserPreferences
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    public init(weatherManager: WeatherServiceManager, preferences: UserPreferences) {
        self.weatherManager = weatherManager
        self.preferences = preferences
    }

    public var body: some View {
        NavigationStack {
            List {
                Section("Automatic Location") {
                    Button {
                        weatherManager.selectCurrentGPSLocation()
                        dismiss()
                    } label: {
                        HStack {
                            Label("Current GPS Location", systemImage: "location.fill")
                                .foregroundStyle(ColorTokens.coolWhite)
                            Spacer()
                            if preferences.weatherUseCurrentLocation {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(ColorTokens.cyanNeon)
                            }
                        }
                    }
                    .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
                }

                if !weatherManager.savedLocations.isEmpty {
                    Section("Saved Locations") {
                        ForEach(weatherManager.savedLocations, id: \.id) { loc in
                            Button {
                                weatherManager.selectSavedLocation(loc)
                                dismiss()
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(loc.name)
                                            .foregroundStyle(ColorTokens.coolWhite)
                                        if !loc.subtitle.isEmpty {
                                            Text(loc.subtitle)
                                                .font(CockpitTypography.microLabel)
                                                .foregroundStyle(ColorTokens.subtleGrey)
                                        }
                                    }
                                    Spacer()
                                    if !preferences.weatherUseCurrentLocation && preferences.selectedWeatherLocationId == loc.id.uuidString {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(ColorTokens.cyanNeon)
                                    }
                                }
                            }
                            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    weatherManager.deleteSavedLocation(loc)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                if !weatherManager.searchResults.isEmpty {
                    Section("Search Results") {
                        ForEach(weatherManager.searchResults) { suggestion in
                            Button {
                                Task {
                                    await weatherManager.saveAndSelectSearchSuggestion(suggestion)
                                    dismiss()
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(suggestion.title)
                                        .foregroundStyle(ColorTokens.coolWhite)
                                    if !suggestion.subtitle.isEmpty {
                                        Text(suggestion.subtitle)
                                            .font(CockpitTypography.microLabel)
                                            .foregroundStyle(ColorTokens.subtleGrey)
                                    }
                                }
                            }
                            .listRowBackground(ColorTokens.surfaceNavy.opacity(0.6))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .cockpitBackground()
            .searchable(text: $query, prompt: "Search city or address")
            .onChange(of: query) { _, newValue in
                weatherManager.updateLocationSearchQuery(newValue)
            }
            .navigationTitle("Weather Locations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(ColorTokens.cyanNeon)
                }
            }
        }
    }
}
