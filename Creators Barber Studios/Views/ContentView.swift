
import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var context
    
    @State private var pin: String = ""
    @State private var errorMessage: String?
    @State private var loggedInUser: UserAccount?
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground
                    .ignoresSafeArea()
                
                VStack(spacing: 36) {
                    
                    // HEADER
                    VStack(spacing: 6) {
                        Text("Creators Barber Studios")
                            .font(.app(34))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity, alignment: .center)
                        
                        Text("Staff Access Portal")
                            .font(.app(18))
                            .foregroundColor(.appAccent)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
                    
                    // LOGIN CARD
                    VStack(spacing: 22) {
                        Text("Enter PIN")
                            .font(.app(22))
                            .foregroundColor(.white)
                        
                        SecureField("4-digit PIN", text: $pin)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.center)
                            .padding()
                            .background(Color.appSurface)
                            .cornerRadius(12)
                            .foregroundColor(.white)
                            .font(.app(22))
                        
                        Button {
                            handleLogin()
                        } label: {
                            Text("LOGIN")
                                .font(.app(22))
                                .foregroundColor(.black)
                                .padding(.vertical, 12)
                                .frame(maxWidth: .infinity)
                                .background(Color.appAccent)
                                .cornerRadius(12)
                                .shadow(color: Color.appAccent.opacity(0.7),
                                        radius: 10, x: 0, y: 6)
                        }
                        
                        if let errorMessage {
                            Text(errorMessage)
                                .font(.app(16))
                                .foregroundColor(.red)
                        }
                    }
                    .padding(28)
                    .background(
                        RoundedRectangle(cornerRadius: 22)
                            .fill(Color.appSurface)
                            .shadow(color: .black.opacity(0.7),
                                    radius: 18, x: 0, y: 10)
                    )
                    .padding(.horizontal, 32)
                    
                    Spacer()
                }
            }
            .navigationDestination(item: $loggedInUser) { user in
                HomeView(
                    user: user,
                    onLogout: {
                        loggedInUser = nil
                        pin = ""
                    }
                )
            }
            
            .onAppear {
                seedUsersIfNeeded()
            }
        }
    }
    
    // MARK: - LOGIN
    
    private func handleLogin() {
        errorMessage = nil
        let trimmedPin = pin.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmedPin.isEmpty else {
            errorMessage = "Please enter your PIN."
            return
        }
        
        let descriptor = FetchDescriptor<UserAccount>(
            predicate: #Predicate { $0.pin == trimmedPin }
        )
        
        do {
            let users = try context.fetch(descriptor)
            print("DEBUG: Found \(users.count) users for PIN \(trimmedPin)")
            if let user = users.first {
                loggedInUser = user
                pin = ""
                errorMessage = nil
            } else {
                errorMessage = "Invalid PIN. Try again."
            }
        } catch {
            errorMessage = "Error checking PIN."
            print("Login fetch error:", error)
        }
    }
    
    // MARK: - SEED USERS
    private func seedUsersIfNeeded() {
        do {
            let existing = try context.fetch(FetchDescriptor<UserAccount>())
            
            // 🔒 If we already have users, DO NOT TOUCH THEM
            if !existing.isEmpty {
                print("DEBUG: Users already exist locally (\(existing.count)). No seeding needed.")
                return
            }
            
            print("DEBUG: No users found. Seeding initial users...")
            
            let initialUsers = [
                UserAccount(pin: "7319", name: "Garrett", isOwner: true),
                UserAccount(pin: "4377", name: "Nick",    isOwner: true),
                UserAccount(pin: "2192", name: "Talia",   isOwner: false),
                UserAccount(pin: "1081", name: "Rob",     isOwner: false),
                UserAccount(pin: "4314", name: "Tre",     isOwner: false),
                UserAccount(pin: "3203", name: "Chase",   isOwner: false)
            ]
            
            initialUsers.forEach { context.insert($0) }
            try context.save()
            
            print("DEBUG: Seeded initial users (\(initialUsers.count)).")
        } catch {
            print("❌ seedUsersIfNeeded error:", error)
        }
    }
}
