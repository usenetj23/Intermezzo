import SwiftUI
import SwiftData
import AppKit
import Carbon.HIToolbox
import ServiceManagement
import CoreLocation
import UserNotifications
import IOKit.hidsystem
import IntermezzoKit

struct AboutPane: View {
    private static let donationPage = URL(string: "https://github.com/sponsors/usenetj23")!

    @State private var copied = false
    @ObservedObject private var updates = AppUpdater.shared

    var body: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.1"
        VStack(spacing: 12) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.system(size: 48))
            Text("Intermezzo").font(.title).bold()
            Text("Version \(version) — break reminder for macOS")
                .foregroundStyle(.secondary)
            Text(L(BreakContent.trivia.randomElement() ?? ""))
                .font(.callout)
                .italic()
                .foregroundStyle(.secondary)
                .padding(.horizontal, 40)
                .font(.callout)
            Divider().frame(width: 260).padding(.top, 12)
            Text("Wsparcie").font(.headline)
            Button {
                NSWorkspace.shared.open(Self.donationPage)
            } label: {
                Label("Postaw kawę…", systemImage: "heart")
            }
            .controlSize(.small)
            Text("Intermezzo jest darmowe i takie zostanie. Żadna funkcja nie zależy od wpłaty.")
                .settingsNote().settingsAnchor("about-intermezzo-jest-darmowe-i-takie-zost")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Divider().frame(width: 260).padding(.top, 8)
            Text("Diagnostyka").font(.headline)
            HStack(spacing: 10) {
                Button("Otwórz logi…") {
                    NSWorkspace.shared.open(URL(fileURLWithPath: Trace.logPath))
                }.settingsAnchor("about-otworz-logi")
                Button("Ustawienia systemowe…") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
                }.settingsAnchor("about-ustawienia-systemowe")
            }
            .controlSize(.small)
            Divider().frame(width: 260).padding(.top, 8)
            Text("Aktualizacje").font(.headline)
            updateControls
            Button {
                DiagnosticsCollector.copyToPasteboard {
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { copied = false }
                }
            } label: {
                Label(LocalizedStringKey(copied ? "Skopiowano do schowka" : "Kopiuj diagnostykę"),
                      systemImage: copied ? "checkmark" : "doc.on.clipboard")
            }
            .controlSize(.small)
            Text("Kopiuje do schowka wersję aplikacji i macOS, model Maca, monitory, stan uprawnień i funkcje, które się wycofały, oraz kilka linii dziennika o świetle i multimediach. Bez nazw sieci, tytułów z kalendarza, miejsc i nazwy użytkownika. Nic nie jest wysyłane: wklej to do zgłoszenia na GitHubie.")
                .settingsNote().settingsAnchor("about-kopiuje-do-schowka-wersje-aplikacji")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static let releasesPage = URL(string: "https://github.com/usenetj23/Intermezzo/releases")!

    @ViewBuilder
    private var updateControls: some View {
        if updates.isAvailable {
            Picker("Nowe wersje", selection: Binding(get: { updates.mode }, set: { updates.setMode($0) })) {
                Text("Tylko gdy sprawdzę sam").tag(UpdateMode.off)
                Text("Sprawdzaj codziennie i pytaj").tag(UpdateMode.notify)
                Text("Instaluj automatycznie").tag(UpdateMode.install)
            }.settingsAnchor("about-nowe-wersje")
            .fixedSize()
            Button("Sprawdź teraz") { updates.checkNow() }.settingsAnchor("about-sprawdz-teraz")
                .disabled(!updates.canCheck)
                .controlSize(.small)
            Text("Aplikacja pobiera z GitHuba opis najnowszego wydania, bez identyfikatora i bez danych o Twoim Macu (GitHub widzi Twój adres IP). Nowa wersja jest instalowana tylko wtedy, gdy jej podpis zgadza się z kluczem wbudowanym w aplikację, a sama aplikacja jest podpisana tym samym certyfikatem Developer ID. W trybie automatycznym instaluje się przy zamknięciu Intermezzo.")
                .settingsNote().settingsAnchor("about-aplikacja-pobiera-z-githuba-opis-naj")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        } else {
            Button("Otwórz stronę wydań") { NSWorkspace.shared.open(Self.releasesPage) }.settingsAnchor("about-otworz-strone-wydan")
                .controlSize(.small)
            Text("Ta kompilacja nie ma klucza do sprawdzania podpisu aktualizacji, więc nie aktualizuje się sama. Nową wersję pobierz ze strony wydań.")
                .settingsNote().settingsAnchor("about-ta-kompilacja-nie-ma-klucza-do-spra")
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }
}

// MARK: - Exercises (edit + assignment)
