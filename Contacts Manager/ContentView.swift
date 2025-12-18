import SwiftUI


struct AppConstants {
    static let hasSeenWelcomeKey = "hasSeenWelcome"
}



 struct WelcomeCard: View {
    @Binding var isShowing: Bool
    @Environment(\.colorScheme) private var colorScheme
     var onGetStarted: () -> Void
    
    // Colors for light mode
    private let lightModeColors = [
        Color(red: 0.95, green: 0.95, blue: 0.98),  // Very light gray/white
        Color(red: 1.0, green: 1.0, blue: 1.0),     // Pure white
        Color(red: 0.97, green: 0.97, blue: 0.99)   // Light gray
    ]
    
    // Colors for dark mode
    private let darkModeColors = [
        Color(red: 0.15, green: 0.15, blue: 0.18),  // Dark gray
        Color(red: 0.1, green: 0.1, blue: 0.12),    // Very dark gray
        Color(red: 0.12, green: 0.12, blue: 0.15)   // Medium dark gray
    ]
    
    // Text colors
    private var textColor: Color {
        colorScheme == .dark ? .white : .black
    }
    
    private var secondaryTextColor: Color {
        colorScheme == .dark ? .white.opacity(0.8) : .black.opacity(0.7)
    }
    
    private var buttonBackground: Color {
        colorScheme == .dark ? .white.opacity(0.2) : .black.opacity(0.1)
    }
    
    private var closeButtonColor: Color {
        colorScheme == .dark ? .white.opacity(0.8) : .black.opacity(0.6)
    }
    
    var body: some View {
        VStack(spacing: 20) {
            // Header with icon
            HStack {
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundColor(.yellow)
                
                Text("Welcome to Contact Purger!")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(textColor)
                
                Spacer()
                
                // Close button
                Button {
                    withAnimation(.spring()) {
                        isShowing = false
                        // Mark as seen
                        UserDefaults.standard.set(true, forKey: AppConstants.hasSeenWelcomeKey)
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(closeButtonColor)
                }
            }
            
            // App description
            VStack(alignment: .leading, spacing: 12) {
                FeatureRowHP(
                    icon: "shuffle",
                    title: "Smart Cleaning",
                    description: "Select random contacts for quick cleanup",
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor
                )
                
                FeatureRowHP(
                    icon: "trash",
                    title: "Safe Deletion",
                    description: "Contacts go to trash for 2 days before permanent removal",
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor
                )
                
                FeatureRowHP(
                    icon: "arrow.uturn.backward",
                    title: "Easy Restore",
                    description: "Recover deleted contacts from trash anytime",
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor
                )
                
                FeatureRowHP(
                    icon: "lock.shield",
                    title: "Privacy First",
                    description: "All data stays on your device - no internet required",
                    textColor: textColor,
                    secondaryTextColor: secondaryTextColor
                )
            }
            
            // Get Started Button
            Button {
                dismissCard()
                onGetStarted()
            } label: {
                Text("Get Started")
                    .font(.headline)
                    .foregroundColor(textColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        Capsule()
                            .fill(buttonBackground)
                    )
            }
        }
        .padding(24)
        .background(
            // Gradient Background - changes based on theme
            LinearGradient(
                colors: colorScheme == .dark ? darkModeColors : lightModeColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .cornerRadius(20)
            .shadow(
                color: colorScheme == .dark ?
                    .black.opacity(0.5) :
                    .gray.opacity(0.3),
                radius: 20,
                x: 0,
                y: 10
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    colorScheme == .dark ?
                        Color.white.opacity(0.1) :
                        Color.black.opacity(0.1),
                    lineWidth: 1
                )
        )
        .padding(.horizontal, 20)
        .transition(.move(edge: .top).combined(with: .opacity))
    }
     
     private func dismissCard() {
            withAnimation(.spring()) {
                isShowing = false
                UserDefaults.standard.set(true, forKey: AppConstants.hasSeenWelcomeKey)
            }
        }
}

struct FeatureRowHP: View {
    let icon: String
    let title: String
    let description: String
    let textColor: Color
    let secondaryTextColor: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.blue) // Keep icon color consistent
                .frame(width: 30, alignment: .center)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(textColor)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(secondaryTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

//struct FeatureRow: View {
//    let icon: String
//    let title: String
//    let description: String
//    
//    var body: some View {
//        HStack(spacing: 12) {
//            Image(systemName: icon)
//                .font(.title3)
//                .foregroundColor(.white)
//                .frame(width: 30, alignment: .center)
//            
//            VStack(alignment: .leading, spacing: 4) {
//                Text(title)
//                    .font(.subheadline)
//                    .fontWeight(.semibold)
//                    .foregroundColor(.white)
//                
//                Text(description)
//                    .font(.caption)
//                    .foregroundColor(.white.opacity(0.9))
//                    .fixedSize(horizontal: false, vertical: true)
//            }
//        }
//    }
//}

struct MainTabView: View {
    @StateObject private var contactsManager = ContactsManager.shared
    @State private var showResultAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""
    
    var body: some View {
        TabView {
            RandomCleanView()
                .tabItem {
                    Label("Clean", systemImage: "shuffle")
                }
                .badge(contactsManager.selectedContactIds.count > 0 ?
                      "\(contactsManager.selectedContactIds.count)" : nil)
            
            AllContactsView()
                .tabItem {
                    Label("All", systemImage: "person.2.fill")
                }
            
            TrashBinView()
                .tabItem {
                    Label("Trash", systemImage: "trash")
                }
                .badge(contactsManager.trashItems.count > 0 ?
                      "\(contactsManager.trashItems.count)" : nil)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
        }
        .tint(.blue)
        .alert(alertTitle, isPresented: $showResultAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .task {
            if contactsManager.permissionGranted {
                contactsManager.loadContacts()
            }
        }
    }
}
