import LocalAuthentication
import SwiftData
import SwiftUI
import UserNotifications

/// Perfil.dc.html (AJU-01 a AJU-07, PER-01, PER-05).
struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var settings: [AppSettings]
    @Query private var debtTypes: [DebtType]
    @State private var alertMessage: String?
    @Environment(\.locale) private var locale

    private let calendar = Calendar.current

    var body: some View {
        if let appSettings = settings.first {
            content(appSettings)
        }
    }

    private func content(_ appSettings: AppSettings) -> some View {
        @Bindable var appSettings = appSettings
        let currentPeriod = FinancialPeriod.period(of: .now, startDay: appSettings.startDay, usePreviousBusinessDay: appSettings.usePreviousBusinessDay, calendar: calendar)
        let trimmedName = appSettings.name.trimmingCharacters(in: .whitespaces)
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    SquareButton(icon: "chevron.left", label: .back) { dismiss() }
                    Text(.settings).scaledFont(24, .heavy)
                }

                // AJU-01.
                HStack(spacing: 14) {
                    Text(appSettings.initials).scaledFont(20, .heavy).foregroundStyle(Color.brandText)
                        .frame(width: 58, height: 58).background(Color.brandSoft, in: Circle())
                        .accessibilityHidden(true)
                    FormField(title: .whatShouldICallYou) {
                        TextField(text: $appSettings.name, prompt: Text(.yourName)) { Text(.yourName) }.scaledFont(15, .bold)
                            .textContentType(.givenName)
                    }
                }
                .card(cornerRadius: 24, padding: 16)
                (Text(.onHomeYouWillSee) + Text(verbatim: " ") + Text(trimmedName.isEmpty ? .hi : .hiUser(trimmedName)).bold().foregroundStyle(Color.text))
                    .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
                    .padding(.leading, 6).padding(.top, -6)

                financialMonthCard(appSettings, period: currentPeriod)

                VStack(spacing: 0) {
                    row {
                        Toggle(biometryLabel, isOn: Binding(get: { appSettings.faceID }, set: { setFaceID(appSettings, $0) }))
                            .tint(Color.success)
                    }
                    Divider().overlay(Color.surfaceSoft)
                    row {
                        // Fuera de un Form, el Picker de menú no muestra su etiqueta.
                        HStack {
                            Text(.appearance)
                            Spacer()
                            Picker(.appearance, selection: $appSettings.appearance) {
                                Text(.appearanceAutomatic).tag(Appearance.automatic)
                                Text(.appearanceLight).tag(Appearance.light)
                                Text(.appearanceDark).tag(Appearance.dark)
                            }
                            .labelsHidden().pickerStyle(.menu).tint(Color.textSecondary)
                        }
                    }
                    Divider().overlay(Color.surfaceSoft)
                    row {
                        // shortcut: cambiar la base no convierte lo ya guardado (se avisa); convertir todo si se pide.
                        HStack {
                            Text(.currency)
                            Spacer()
                            Picker(.currency, selection: $appSettings.baseCurrency) {
                                ForEach(ExchangeRates.currencies, id: \.self) { Text($0) }
                            }
                            .labelsHidden().pickerStyle(.menu).tint(Color.textSecondary)
                        }
                    }
                    Divider().overlay(Color.surfaceSoft)
                    // AJU-08: cambia toda la app al instante (ver RootView).
                    row {
                        HStack {
                            Text(.language)
                            Spacer()
                            Picker(.language, selection: Binding(get: { appSettings.appLanguage }, set: { appSettings.language = $0 })) {
                                ForEach(AppLanguage.allCases, id: \.self) { Text(verbatim: $0.name) }
                            }
                            .labelsHidden().pickerStyle(.menu).tint(Color.textSecondary)
                        }
                    }
                    Divider().overlay(Color.surfaceSoft)
                    row {
                        Toggle(.notifications, isOn: Binding(get: { appSettings.notificationsEnabled }, set: { setNotifications(appSettings, $0) }))
                            .tint(Color.success)
                    }
                    Divider().overlay(Color.surfaceSoft)
                    NavigationLink { DebtTypesView().tabBarInset() } label: {
                        row {
                            HStack {
                                Text(.debtTypes)
                                Spacer()
                                Text(verbatim: "\(debtTypes.count)").foregroundStyle(Color.textSecondary)
                                Image(systemName: "chevron.right").scaledFont(13, .bold).foregroundStyle(Color.textSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                .scaledFont(14, .semibold)
                .padding(.horizontal, 16).padding(.vertical, 2)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 24))
            }
            .foregroundStyle(Color.text)
            .padding(.horizontal, 20).padding(.top, 8).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color.appBackground)
        .toolbar(.hidden, for: .navigationBar)
        .alert(alertMessage ?? "", isPresented: Binding(get: { alertMessage != nil }, set: { if !$0 { alertMessage = nil } })) {
            Button(.ok, role: .cancel) {}
        }
        // El periodo y los avisos dependen del día de inicio y del día hábil.
        .onChange(of: appSettings.startDay) { sync() }
        .onChange(of: appSettings.usePreviousBusinessDay) { sync() }
        // Los recordatorios ya programados tienen el texto en el idioma anterior.
        .onChange(of: appSettings.language) { sync() }
        .onChange(of: appSettings.baseCurrency) { _, newCurrency in
            try? modelContext.save()
            alertMessage = String(.currencyChanged(newCurrency), locale: locale)
        }
    }

    /// AJU-02: PER-01, PER-03 y PER-05.
    private func financialMonthCard(_ appSettings: AppSettings, period: FinancialPeriod.Period) -> some View {
        @Bindable var appSettings = appSettings
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(.yourFinancialMonth).scaledFont(16, .heavy)
                Text(.financialMonthDescription)
                    .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
            }
            HStack {
                Text(.startsOnDay).scaledFont(14, .semibold)
                Spacer()
                HStack(spacing: 4) {
                    dayButton("−", .previousDay) { appSettings.startDay = FinancialPeriod.shiftDay(appSettings.startDay, -1) }
                    Text(verbatim: "\(appSettings.startDay)").scaledFont(22, .heavy).foregroundStyle(Color.brandText)
                        .frame(minWidth: 44).contentTransition(.numericText())
                        .accessibilityLabel(Text(.startDayN(appSettings.startDay)))
                    dayButton("+", .nextDay) { appSettings.startDay = FinancialPeriod.shiftDay(appSettings.startDay, 1) }
                }
            }
            .padding(.leading, 14).padding(8)
            .background(Color.appBackground, in: RoundedRectangle(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 2) {
                Text(.currentPeriod).scaledFont(12, .semibold).foregroundStyle(Color.brandText)
                Text(DateText.periodRange(period, withYear: true, locale: locale, calendar: calendar)).scaledFont(17, .heavy)
                Text(FinancialPeriod.nextPeriodText(of: period, today: .now, locale: locale, calendar: calendar))
                    .scaledFont(12, .medium).foregroundStyle(Color.textSecondary)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.brandSoft, in: RoundedRectangle(cornerRadius: 16))

            Toggle(isOn: $appSettings.usePreviousBusinessDay.animation()) {
                Text(.usePreviousBusinessDay).scaledFont(13, .semibold)
            }
            .tint(Color.success)
        }
        .card(cornerRadius: 24, padding: 16)
    }

    private func dayButton(_ symbol: String, _ label: LocalizedStringResource, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy) { action() } } label: {
            Text(verbatim: symbol).scaledFont(20, .bold)
                .frame(width: 40, height: 40)
                .background(Color.surface, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(Text(label))
    }

    private func row(@ViewBuilder _ content: () -> some View) -> some View {
        // Toda la fila responde al toque, no solo el texto (el NavigationLink usa estilo plano).
        content().frame(minHeight: 48).contentShape(Rectangle())
    }

    private var biometryLabel: LocalizedStringResource {
        let authContext = LAContext()
        _ = authContext.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch authContext.biometryType {
        case .touchID: return .touchIdUnlock
        case .opticID: return .opticIdUnlock
        default: return .faceIdUnlock
        }
    }

    /// AJU-03: solo se activa si el dispositivo puede autenticar (biometría o código).
    private func setFaceID(_ appSettings: AppSettings, _ enable: Bool) {
        if enable && !LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) {
            alertMessage = String(.biometricsNotSetUp, locale: locale)
            return
        }
        appSettings.faceID = enable
    }

    /// AJU-06: al activar se pide permiso; al desactivar, `sync` cancela todo lo pendiente.
    private func setNotifications(_ appSettings: AppSettings, _ enable: Bool) {
        appSettings.notificationsEnabled = enable
        guard enable else { return sync() }
        Task {
            let notificationCenter = UNUserNotificationCenter.current()
            let granted = (try? await notificationCenter.requestAuthorization(options: [.alert, .sound])) ?? false
            if !granted {
                appSettings.notificationsEnabled = false
                alertMessage = String(.notificationsBlocked, locale: locale)
            }
            sync()
        }
    }

    private func sync() {
        try? modelContext.save()
        let context = modelContext
        Task { await ReminderScheduler.sync(context) }
    }
}

/// Tipos de deuda con su uso; los que no tienen deudas se pueden borrar (AJU-07).
struct DebtTypesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \DebtType.name) private var debtTypes: [DebtType]
    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                SquareButton(icon: "chevron.left", label: .back) { dismiss() }
                Text(.debtTypes).scaledFont(24, .heavy)
            }
            .padding(.horizontal, 20)
            List {
                Section {
                    ForEach(debtTypes) { debtType in
                        HStack(spacing: 12) {
                            DebtTypeBadge(debtType: debtType)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(debtType.name.translated(locale)).scaledFont(15, .semibold)
                                Text(debtType.debts.isEmpty ? .noDebtsYet : debtType.debts.count == 1 ? .oneDebt : .nDebts(debtType.debts.count))
                                    .scaledFont(12).foregroundStyle(Color.textSecondary)
                            }
                        }
                        .listRowBackground(Color.surface)
                        .deleteDisabled(!debtType.debts.isEmpty)
                    }
                    .onDelete { offsets in
                        offsets.map { debtTypes[$0] }.forEach(modelContext.delete)
                        try? modelContext.save()
                    }
                } footer: {
                    Text(.debtTypesFooter)
                        .foregroundStyle(Color.textSecondary)
                }
            }
            .scrollContentBackground(.hidden)
        }
        .foregroundStyle(Color.text)
        .padding(.top, 8)
        .background(Color.appBackground)
        .toolbar(.hidden, for: .navigationBar)
    }
}
