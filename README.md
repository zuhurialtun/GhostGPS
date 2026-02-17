# GhostGPS

## Overview

GhostGPS is a Flutter-based GPS spoofing application designed to simulate a user's location on a map. It allows users to select a location on a map and "fly" to it, updating their simulated GPS coordinates in real-time.

## Features

- **Map Interface**: Interactive map to select a destination.
- **Route Visualization**: Draws a polyline between the current and destination locations.
- **Real-time Updates**: Simulates movement along the route with smooth transitions.
- **Location Simulation**: Uses `geolocator` to mock the device's location.
- **User Control**: Start and stop the simulation at any time.

## Getting Started

### Prerequisites

- Flutter SDK (version 3.0.0 or higher)
- Android Studio or VS Code with Flutter extension
- Android device or emulator configured for location simulation

### Installation

1. Clone the repository:

    ```bash
    git clone <repository-url>
    cd GhostGPS
    ```

2. Install dependencies:

    ```bash
    flutter pub get
    ```

3. Configure Location Permissions:
    - **Android**: Ensure `AndroidManifest.xml` has the necessary location permissions.
    - **iOS**: Configure `Info.plist` for location usage descriptions.

### Running the App

1. Start the emulator or connect a physical device.
2. Run the app:
    ```bash
    flutter run
    ```

## Usage

1. **Select Destination**: Tap on the map to choose a location.
2. **Start Simulation**: Tap the "Start" button.
3. **Monitor Movement**: Watch the marker move along the route.
4. **Stop Simulation**: Tap the "Stop" button to return to real GPS.

## Project Structure

```
GhostGPS/
├── lib/
│   ├── main.dart             # Application entry point
│   ├── screens/
│   │   ├── map_screen.dart   # Main map interface
│   │   └── home_screen.dart  # Initial screen with controls
│   ├── services/
│   │   └── location_service.dart # GPS simulation logic
│   ├── models/
│   │   └── location_point.dart # Data model for coordinates
│   └── widgets/
│       └── route_painter.dart  # Custom map polyline painter
├── android/
├── ios/
├── pubspec.yaml              # Dependencies and configuration
└── README.md                 # Project documentation
```

## Dependencies

- `google_maps_flutter`: For map display and interaction.
- `geolocator`: For accessing device location.
- `flutter_polyline_points`: For generating polylines.
- `provider`: For state management.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Contact

For any questions or concerns, please contact [Your Name/Team].
