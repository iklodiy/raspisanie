import SwiftUI
import WidgetKit
import PhotosUI

@main
struct RaspisanieApp: App {
    var body: some Scene {
        WindowGroup { SettingsView() }
    }
}

struct SettingsView: View {
    @State private var cfg = ConfigStore.load()
    @State private var sizeIdx = 1
    @State private var pickerItem: PhotosPickerItem?
    @State private var photoMsg = ""

    private let accentPresets = ["1F4FD8", "7C3AED", "0F9D6B", "E8590C", "D6336C", "0E9AA7", "D62839"]

    private var family: WidgetFamily {
        sizeIdx == 0 ? .systemSmall : (sizeIdx == 2 ? .systemLarge : .systemMedium)
    }
    private var dims: CGSize {
        sizeIdx == 0 ? CGSize(width: 158, height: 158)
            : (sizeIdx == 2 ? CGSize(width: 338, height: 354) : CGSize(width: 338, height: 158))
    }
    private var accentBinding: Binding<Color> {
        Binding(
            get: { Color(UIColor(hex: cfg.accent)) },
            set: { cfg.accent = UIColor($0).hexString }
        )
    }
    private var bgColorBinding: Binding<Color> {
        Binding(
            get: { Color(UIColor(hex: cfg.bgColor)) },
            set: { cfg.bgColor = UIColor($0).hexString }
        )
    }

    private var preview: some View {
        VStack(spacing: 10) {
            Picker("Размер", selection: $sizeIdx) {
                Text("Малый").tag(0)
                Text("Средний").tag(1)
                Text("Большой").tag(2)
            }
            .pickerStyle(.segmented)
            TimelineView(.periodic(from: Date(), by: 30)) { ctx in
                ScheduleView(state: School.state(at: ctx.date), now: ctx.date, cfg: cfg, family: family)
                    .padding(14)
                    .frame(width: dims.width, height: dims.height, alignment: .topLeading)
                    .background(BackgroundView(cfg: cfg))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .frame(maxWidth: .infinity)
        }
        .listRowBackground(Color.clear)
    }

    private var themeGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
            ForEach(Themes.list) { t in
                Button {
                    cfg.theme = t.id
                    cfg.bgMode = "theme"
                } label: {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color(UIColor(hex: t.bg)))
                            .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 1))
                            .frame(width: 16, height: 16)
                        Text(t.name).font(.footnote)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cfg.theme == t.id ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private var fontGrid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
            ForEach(Fonts.available) { fd in
                Button {
                    cfg.font = fd.id
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Физика 12:30")
                            .font(Fonts.font(fd.id, size: 15, weight: .regular))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(fd.name)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(cfg.font == fd.id ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                    .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private var accentRow: some View {
        HStack(spacing: 10) {
            ForEach(accentPresets, id: \.self) { hex in
                Circle()
                    .fill(Color(UIColor(hex: hex)))
                    .frame(width: 28, height: 28)
                    .overlay(Circle().stroke(cfg.accent.uppercased() == hex ? Color.primary : Color.clear, lineWidth: 2.5))
                    .onTapGesture { cfg.accent = hex }
            }
            ColorPicker("Свой цвет", selection: accentBinding).labelsHidden()
        }
        .padding(.vertical, 4)
    }

    private func savePhoto(_ img: UIImage) {
        let maxSide: CGFloat = 900
        let longest = max(img.size.width, img.size.height)
        let k = longest > 0 ? min(1, maxSide / longest) : 1
        let size = CGSize(width: img.size.width * k, height: img.size.height * k)
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let small = UIGraphicsImageRenderer(size: size, format: fmt).image { _ in
            img.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let u = ConfigStore.groupURL()?.appendingPathComponent("background.jpg"),
              let data = small.jpegData(compressionQuality: 0.85) else {
            photoMsg = "Не удалось сохранить: нет связи с виджетом. Положите файл background.jpg в папку Shared на GitHub (см. подсказку ниже)."
            return
        }
        do {
            try data.write(to: u, options: .atomic)
            BackgroundImage.invalidate()
            photoMsg = "Фото сохранено."
            cfg.bgMode = "photo"
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            photoMsg = "Ошибка записи файла."
        }
    }

    private func removePhoto() {
        if let u = ConfigStore.groupURL()?.appendingPathComponent("background.jpg") {
            try? FileManager.default.removeItem(at: u)
        }
        BackgroundImage.invalidate()
        photoMsg = "Фото убрано."
        cfg.bgMode = "theme"
        WidgetCenter.shared.reloadAllTimelines()
    }

    var body: some View {
        NavigationView {
            Form {
                Section { preview }
                Section(header: Text("Тема")) { themeGrid }
                Section(header: Text("Цвет акцента")) { accentRow }
                Section(header: Text("Фон виджета"),
                        footer: Text("Фото хранится в общей папке приложения и виджета. Если связи нет, добавьте файл background.jpg (лучше до 1 МБ) в папку Shared на GitHub: виджет возьмёт его оттуда.")) {
                    Picker("Фон", selection: $cfg.bgMode) {
                        Text("Тема").tag("theme")
                        Text("Цвет").tag("color")
                        Text("Фото").tag("photo")
                    }
                    .pickerStyle(.segmented)
                    if cfg.bgMode == "color" {
                        ColorPicker("Цвет фона", selection: bgColorBinding)
                    }
                    if cfg.bgMode == "photo" {
                        PhotosPicker(selection: $pickerItem, matching: .images) {
                            Label("Выбрать фото", systemImage: "photo")
                        }
                        HStack {
                            Text("Затемнение")
                            Slider(value: $cfg.bgDim, in: 0...0.8)
                        }
                        HStack {
                            Text("Размытие")
                            Slider(value: $cfg.bgBlur, in: 0...20)
                        }
                        Button("Убрать фото", role: .destructive) { removePhoto() }
                        if !photoMsg.isEmpty {
                            Text(photoMsg).font(.footnote).foregroundColor(.secondary)
                        }
                    }
                }
                Section(header: Text("Шрифт и размер")) {
                    fontGrid
                    Picker("Размер текста", selection: $cfg.scale) {
                        Text("Мелкий").tag(0.9)
                        Text("Обычный").tag(1.0)
                        Text("Крупный").tag(1.15)
                    }
                    .pickerStyle(.segmented)
                }
                Section(header: Text("Показывать")) {
                    Toggle("Следующий урок", isOn: $cfg.showNext)
                    Toggle("Список уроков", isOn: $cfg.showList)
                    Toggle("Полоса прогресса", isOn: $cfg.showProgress)
                    Toggle("Точки уроков", isOn: $cfg.showDots)
                    Toggle("Значки предметов", isOn: $cfg.emoji)
                    Toggle("Приветствие (большой виджет)", isOn: $cfg.showGreeting)
                    Toggle("До выходных (большой виджет)", isOn: $cfg.showWeekend)
                    Toggle("До каникул (большой виджет)", isOn: $cfg.showVacation)
                }
                Section(header: Text("Цвета состояний"),
                        footer: Text("Включено: перемена зелёная, последние 5 минут урока оранжевые. Выключено: всё в цвете акцента.")) {
                    Toggle("Цвета по смыслу", isOn: $cfg.smartColors)
                }
                Section(footer: Text(ConfigStore.isShared
                    ? "Связь с виджетом работает: настройки применяются сразу."
                    : "Связь с виджетом недоступна при такой установке. Виджет будет показываться с настройками по умолчанию (файл Shared/Config.swift), а изменения здесь видны только в предпросмотре.")) {
                    EmptyView()
                }
                Section(footer: Text("Чтобы добавить виджет, зажмите пустое место на экране «Домой», нажмите «+» и найдите «Расписание».")) {
                    EmptyView()
                }
            }
            .navigationTitle("Расписание")
        }
        .navigationViewStyle(.stack)
        .onChange(of: cfg) { c in
            ConfigStore.save(c)
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: pickerItem) { item in
            guard let item = item else { return }
            Task { @MainActor in
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    savePhoto(img)
                } else {
                    photoMsg = "Не удалось открыть фото."
                }
            }
        }
    }
}
