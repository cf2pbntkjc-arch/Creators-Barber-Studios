//
//  HomeView.swift
//  Creators Barber Studios
//

import SwiftUI

struct HomeView: View {

    let user: UserAccount
    let onLogout: () -> Void

    var body: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {

                    // MARK: - Header
                    headerSection

                    // MARK: - Main Dashboard Buttons
                    VStack(spacing: 18) {

                        // Cash register entry (everyone)
                        NavigationLink {
                            CashRegisterEntryView(user: user)
                        } label: {
                            dashboardButton(
                                title: "Cash Register",
                                subtitle: "Enter cash & card totals"
                            )
                        }

                        // Owner register overview (only owners)
                        if user.isOwner {
                            NavigationLink {
                                OwnerCashRegisterView()
                            } label: {
                                dashboardButton(
                                    title: "Owner Register",
                                    subtitle: "View & edit all staff totals"
                                )
                            }

                            NavigationLink {
                                EmployeeSettingsView(currentUser: user)
                            } label: {
                                dashboardButton(
                                    title: "Employee Settings",
                                    subtitle: "Add / edit / remove staff"
                                )
                            }
                        }

                        // Photos (everyone)
                        NavigationLink {
                            PhotosView(user: user)
                        } label: {
                            dashboardButton(
                                title: "Photos",
                                subtitle: "Upload & share shop images"
                            )
                        }

                        // Payroll (Talia gets admin + personal, others only personal)
                        if user.name == "Talia" {
                            NavigationLink {
                                PayrollAdminView(currentUser: user)
                            } label: {
                                dashboardButton(
                                    title: "Payroll Admin",
                                    subtitle: "Enter staff payroll numbers"
                                )
                            }
                        

                            NavigationLink {
                                MyPayrollView(user: user)
                            } label: {
                                dashboardButton(
                                    title: "My Payroll",
                                    subtitle: "View my pay & export PDF"
                                )
                            }
                        } else {
                            NavigationLink {
                                MyPayrollView(user: user)
                            } label: {
                                dashboardButton(
                                    title: "My Payroll",
                                    subtitle: "View my pay & export PDF"
                                )
                            }
                        }
                    }
                    .padding(.top, 8)

                    Spacer(minLength: 24)

                    // MARK: - Logout
                    Button(role: .destructive) {
                        onLogout()
                    } label: {
                        Text("Logout")
                            .font(.app(18))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.clear)
                            .foregroundColor(.appAccent)
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color.appAccent, lineWidth: 1)
                            )
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 12)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Subviews

    private var headerSection: some View {
        VStack(spacing: 6) {
            Text("Creators Barber Studios")
                .font(.app(32))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .center)

            Text("Welcome, \(user.name)")
                .font(.app(22))
                .foregroundColor(.appAccent)
                .frame(maxWidth: .infinity, alignment: .center)

            Text(user.isOwner ? "Owner Dashboard" : "Employee Dashboard")
                .font(.app(16))
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .frame(maxWidth: .infinity)
    }

    private func dashboardButton(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.app(20))
                .foregroundColor(.white)

            Text(subtitle)
                .font(.app(14))
                .foregroundColor(.gray)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.appSurface)
                .shadow(color: .black.opacity(0.7),
                        radius: 12,
                        x: 0,
                        y: 8)
        )
    }
}
