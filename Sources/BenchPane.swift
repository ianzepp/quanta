import SwiftUI

struct BenchPane: View {
  @EnvironmentObject var lab: BenchmarkState
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 0) {
        sidebar.frame(width: 288).background(panel)
        rule.frame(width: 1)
        VStack(spacing: 0) {
          editor.padding(.horizontal, 22).padding(.vertical, 16).disabled(lab.running)
          rule.frame(height: 1)
          results
          rule.frame(height: 1)
          response.padding(.horizontal, 22).padding(.vertical, 14).background(panel.opacity(0.45))
        }
      }
      rule.frame(height: 1)
      HStack(spacing: 8) {
        Circle().fill(lab.running ? blue : mint).frame(width: 7, height: 7)
        Text(lab.reading ? "Reading headers" : lab.phase)
        if !lab.rows.isEmpty { Text(" ·  \(lab.completed) of \(lab.rows.count) measured") }
        Spacer()
        Text(
          lab.running
            ? "Temporary weights will be removed after the run" : "Gradus → MLX-LM  ·  Local only")
      }.lineLimit(1).font(.system(size: 11, weight: .medium)).foregroundStyle(dim)
        .padding(.horizontal, 20).frame(height: 34).background(panel)
    }
    .alert(
      "Benchmark",
      isPresented: Binding(get: { lab.issue != nil }, set: { if !$0 { lab.issue = nil } })
    ) {
      Button("OK") { lab.issue = nil }
    } message: {
      Text(lab.issue ?? "")
    }
  }

  var sidebar: some View {
    VStack(alignment: .leading, spacing: 13) {
      Group {
        HStack {
          Caption("Models  ·  \(lab.selected.count)")
          Spacer()
          Button {
            lab.choose()
          } label: {
            Label("Add…", systemImage: "plus")
          }.controlSize(.small)
        }
        ScrollView {
          VStack(alignment: .leading, spacing: 10) {
            if lab.models.isEmpty {
              Button {
                lab.choose()
              } label: {
                VStack(spacing: 8) {
                  Image(systemName: "square.stack.3d.up").font(.title2).foregroundStyle(blue)
                  Text("Add SafeTensors models").bold()
                  Text("Include config.json and tokenizer files in each model folder.")
                    .foregroundStyle(dim).font(.caption).multilineTextAlignment(.center)
                }.padding(12).frame(maxWidth: .infinity).background(
                  .white.opacity(0.04), in: .rect(cornerRadius: 8))
              }.buttonStyle(.plain)
            }
            ForEach(lab.models) { source in
              HStack(spacing: 6) {
                Toggle(
                  isOn: Binding(
                    get: { lab.selected.contains(source.id) },
                    set: { on in
                      if on {
                        lab.selected.insert(source.id)
                      } else {
                        lab.selected.remove(source.id)
                      }
                    })
                ) {
                  VStack(alignment: .leading, spacing: 3) {
                    Text(source.title).lineLimit(1).truncationMode(.middle).font(
                      .system(size: 12, weight: .semibold))
                    Text(
                      "\(source.dtype)  ·  \(source.model.size.bytesText)  ·  \(source.model.tensors.count) tensors"
                    ).foregroundStyle(dim).font(.caption)
                  }.frame(maxWidth: .infinity, alignment: .leading)
                }.toggleStyle(.checkbox).help(source.id.path)
                Button {
                  lab.models.removeAll { $0.id == source.id }
                  lab.selected.remove(source.id)
                } label: {
                  Image(systemName: "xmark").font(.caption).foregroundStyle(dim)
                }.buttonStyle(.plain).help("Remove from comparison")
              }
            }
          }
        }.frame(minHeight: 105, maxHeight: 200)
        rule.frame(height: 1)
        Caption("Target quantizations")
        HStack(spacing: 6) {
          ForEach(lab.formats.prefix(3), id: \.self) { target in targetButton(target) }
        }
        HStack(spacing: 6) {
          ForEach(lab.formats.suffix(2), id: \.self) { target in targetButton(target) }
        }
        HStack {
          Text("Affine groups")
          Spacer()
          Picker("Group size", selection: $lab.group) {
            ForEach([32, 64, 128], id: \.self) { Text(String($0)) }
          }.labelsHidden().frame(width: 83)
        }.controlSize(.small)
        HStack {
          Text("Affine scales")
          Spacer()
          Picker("Scale type", selection: $lab.scale) {
            ForEach(["BF16", "F16", "F32"], id: \.self) { Text($0) }
          }.labelsHidden().frame(width: 83)
        }.controlSize(.small)
        rule.frame(height: 1)
        Button {
          lab.pickPython()
        } label: {
          HStack {
            Image(systemName: lab.pythonFound ? "terminal" : "exclamationmark.triangle")
              .foregroundStyle(lab.pythonFound ? mint : .orange)
            Text(lab.pythonFound ? "MLX environment" : "Choose MLX Python…")
            Spacer()
            Image(systemName: "chevron.right").font(.caption)
          }
        }.buttonStyle(.plain).help(lab.python.path)
        if !lab.pythonFound {
          Text("Select a Python executable with mlx-lm installed.").fixedSize(
            horizontal: false, vertical: true
          ).font(.caption).foregroundStyle(dim)
        }
      }.disabled(lab.locked)
      Spacer(minLength: 0)
      Text(
        "\(lab.selected.count) \(lab.selected.count==1 ? "model":"models")  ×  \(lab.targets.count) \(lab.targets.count==1 ? "target":"targets")  ·  \(lab.count) \(lab.count==1 ? "run":"runs")"
      )
      .font(.caption).foregroundStyle(dim)
      Button {
        if lab.running { lab.cancel() } else { lab.start() }
      } label: {
        Label(
          lab.running ? "Stop benchmark" : "Run benchmark",
          systemImage: lab.running ? "stop.fill" : "play.fill"
        )
        .font(.system(size: 13, weight: .bold)).foregroundStyle(baseColor)
        .frame(maxWidth: .infinity).frame(height: 39)
        .background(lab.running ? Color.orange : mint, in: .rect(cornerRadius: 9))
      }.buttonStyle(.plain).disabled(!lab.running && !lab.canRun)
        .opacity(lab.running || lab.canRun ? 1 : 0.45)
    }.padding(20)
  }

  func targetButton(_ label: String) -> some View {
    let on = lab.targets.contains(label)
    return Button {
      if on { lab.targets.remove(label) } else { lab.targets.insert(label) }
    } label: {
      HStack(spacing: 4) {
        Image(systemName: on ? "checkmark.circle.fill" : "circle")
        Text(label).font(.system(size: 12, weight: .semibold))
      }.foregroundStyle(on ? mint : dim).frame(maxWidth: .infinity).frame(height: 31)
        .background(on ? mint.opacity(0.12) : .black.opacity(0.2), in: .rect(cornerRadius: 7))
        .contentShape(Rectangle())
    }.buttonStyle(.plain).accessibilityValue(on ? "Selected" : "Not selected")
  }

  var editor: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack {
        Caption("Input prompt")
        Spacer()
        Toggle("Chat template", isOn: $lab.chat).toggleStyle(.checkbox).controlSize(.small)
      }
      TextEditor(text: $lab.prompt).font(.system(size: 14)).scrollContentBackground(.hidden)
        .padding(9).frame(height: 77).background(.white.opacity(0.045), in: .rect(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(rule))
        .accessibilityLabel("Benchmark prompt")
      HStack(spacing: 15) {
        Picker("Decode steps", selection: $lab.steps) {
          ForEach([16, 32, 64, 128, 256, 512], id: \.self) { Text(String($0)) }
        }.frame(width: 155)
        Picker("Trials", selection: $lab.repeats) {
          ForEach([1, 3, 5, 7], id: \.self) { Text(String($0)) }
        }.frame(width: 106)
        Spacer()
        Text("1 warm-up  ·  Fresh KV cache").font(.caption).foregroundStyle(dim)
      }.controlSize(.small)
    }
  }
  var results: some View {
    VStack(spacing: 0) {
      HStack(spacing: 10) {
        Text("Benchmark results").font(.system(size: 16, weight: .semibold))
        Text("Median tokens/s").font(.caption).foregroundStyle(dim)
        Spacer()
        Button {
          lab.save()
        } label: {
          Label("Save JSON…", systemImage: "square.and.arrow.up")
        }
        .disabled(lab.running || lab.rows.isEmpty).controlSize(.small)
      }.padding(.horizontal, 22).frame(height: 48)
      HStack(spacing: 8) {
        Caption("Model").frame(maxWidth: .infinity, alignment: .leading)
        Caption("Target").frame(width: 96, alignment: .leading)
        Caption("Size").frame(width: 68, alignment: .trailing)
        Caption("Quantize").frame(width: 69, alignment: .trailing)
        Caption("Prefill").frame(width: 80, alignment: .trailing)
        Caption("Decode").frame(width: 76, alignment: .trailing)
        Caption("Status").frame(width: 92, alignment: .trailing)
      }.padding(.horizontal, 22).frame(height: 30).background(panel)
      if lab.rows.isEmpty {
        VStack(spacing: 8) {
          Image(systemName: "gauge.with.dots.needle.67percent").font(.system(size: 30))
            .foregroundStyle(blue)
          Text("Compare local models").font(.headline)
          Text("Quanta converts every selection first, then starts the inference server.").font(
            .callout
          ).foregroundStyle(dim).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity, maxHeight: .infinity)
      } else {
        ScrollView {
          LazyVStack(spacing: 0) {
            ForEach(lab.rows) { r in resultRow(r) }
          }
        }
      }
    }.frame(minHeight: 175, maxHeight: .infinity)
  }
  func rate(_ value: Double?, peak: Double, color: Color, width: CGFloat) -> some View {
    let ratio = (value ?? 0) / max(1, peak)
    return Text(value.map { String(format: "%.1f", $0) } ?? "—").foregroundStyle(color).bold()
      .frame(width: width, alignment: .trailing)
      .overlay(alignment: .bottomTrailing) {
        Capsule().fill(color.opacity(0.52)).frame(width: width * ratio, height: 2).offset(y: 5)
      }
  }

  func resultRow(_ row: BenchRow) -> some View {
    let selected = row.id == lab.detail?.id
    let status =
      row.status == "Quantizing" ? String(format: "%.0f%%", row.progress * 100) : row.status
    let ink: Color = row.failure != nil ? .orange : (row.status == "Done" ? mint : dim)
    return Button {
      lab.focus = row.id
    } label: {
      HStack(spacing: 8) {
        Text(row.model).frame(maxWidth: .infinity, alignment: .leading).truncationMode(.middle)
        Text(row.target).frame(width: 96, alignment: .leading)
        Text(row.bytes?.bytesText ?? "—").foregroundStyle(dim).frame(
          width: 68, alignment: .trailing)
        Text(row.conversionSeconds.map { String(format: "%.2f s", $0) } ?? "—").foregroundStyle(dim)
          .frame(width: 69, alignment: .trailing)
        rate(row.prefill, peak: lab.rows.compactMap(\.prefill).max() ?? 0, color: blue, width: 80)
        rate(row.decode, peak: lab.rows.compactMap(\.decode).max() ?? 0, color: mint, width: 76)
        Text(status).foregroundStyle(ink).frame(width: 92, alignment: .trailing)
      }.font(.system(size: 12)).monospacedDigit().lineLimit(1).padding(.horizontal, 22).frame(
        height: 35
      )
      .background(selected ? blue.opacity(0.14) : .clear)
      .overlay(alignment: .leading) { if selected { Rectangle().fill(blue).frame(width: 3) } }
      .overlay(alignment: .bottom) { rule.frame(height: 0.5) }.contentShape(Rectangle())
    }.buttonStyle(.plain).help(row.model + " · " + row.recipe)
  }
  var response: some View {
    VStack(alignment: .leading, spacing: 9) {
      HStack {
        Caption("Generated answer")
        if let r = lab.detail { Text(r.recipe).font(.caption.monospaced()).foregroundStyle(dim) }
        Spacer()
        if let m = lab.detail?.trials.last {
          Text("\(m.promptTokens) prompt tokens  ·  \(m.decodeTokens) decode steps").font(.caption)
            .foregroundStyle(dim)
        }
      }
      ScrollView {
        VStack(alignment: .leading, spacing: 6) {
          if let r = lab.detail {
            if let error = r.failure {
              Text(error).foregroundStyle(.orange)
            } else if let m = r.trials.last {
              if lab.originalPrompt != lab.prompt {
                Text("Measured prompt · " + (lab.originalPrompt ?? "")).foregroundStyle(dim)
              }
              Text(m.text.isEmpty ? "The model immediately emitted an end token." : m.text)
              Text(
                "Last trial  ·  "
                  + String(
                    format: "%.2f ms prefill  ·  %.2f ms per decode step", m.prefillSeconds * 1000,
                    m.decodeSeconds * 1000 / Double(m.decodeTokens))
              ).font(.caption).foregroundStyle(dim)
            } else {
              Text(r.status).foregroundStyle(dim)
            }
          } else {
            Text("Select a result to inspect the model’s response and timings.").foregroundStyle(
              dim)
          }
        }.font(.system(size: 13)).textSelection(.enabled).frame(
          maxWidth: .infinity, alignment: .leading)
      }
    }.frame(height: 126)
  }
}
