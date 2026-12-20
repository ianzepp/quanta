import Metal
import SwiftUI

let mint = Color(red: 0.38, green: 0.91, blue: 0.77)
let blue = Color(red: 0.54, green: 0.63, blue: 1)
let baseColor = Color(red: 0.065, green: 0.076, blue: 0.097)
let panel = Color(red: 0.095, green: 0.109, blue: 0.134)
let dim = Color.white.opacity(0.60)
let rule = Color.white.opacity(0.09)

struct Caption: View {
  let text: String
  init(_ text: String) { self.text = text }
  var body: some View {
    Text(text.uppercased()).font(.system(size: 10, weight: .semibold)).tracking(1.2)
      .foregroundStyle(dim)
  }
}

struct Choice<T: Hashable>: View {
  let values: [T]
  @Binding var selection: T
  let label: (T) -> String
  var body: some View {
    HStack(spacing: 3) {
      ForEach(values, id: \.self) { v in
        Button {
          selection = v
        } label: {
          Text(label(v)).font(.system(size: 12, weight: .semibold))
            .foregroundStyle(v == selection ? mint : dim)
            .frame(maxWidth: .infinity).frame(height: 29)
            .background(v == selection ? mint.opacity(0.13) : .clear, in: .rect(cornerRadius: 6))
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
      }
    }.padding(3).background(.black.opacity(0.23), in: .rect(cornerRadius: 8))
  }
}

struct Dashboard: View {
  @EnvironmentObject var state: Workspace
  @EnvironmentObject var lab: BenchmarkState
  @State private var dropping = false
  @State private var onlyEligible = false
  @State private var chart = "Distribution"
  @State private var anchor = 0
  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 12) {
        Image(systemName: "chart.bar.xaxis").font(.title3.bold()).foregroundStyle(mint)
        Text("Quanta").font(.system(size: 17, weight: .bold))
        Divider().frame(height: 18)
        Choice(values: [false, true], selection: $state.benchmark) { $0 ? "Benchmark" : "Quantize" }
          .frame(width: 220).disabled(state.busy || state.loading || lab.locked)
        Spacer()
        if state.benchmark {
          if lab.running || lab.reading { ProgressView().controlSize(.small) }
          Text("Inference testing").foregroundStyle(dim)
        } else {
          if state.loading { ProgressView().controlSize(.small) }
          Button {
            state.choose()
          } label: {
            Label("Open file…", systemImage: "folder")
          }.disabled(state.busy)
          Menu {
            Button("Open synthetic sample") { state.demo() }
            if let url = state.plan?.model.url {
              Button("Show source in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
              }
            }
          } label: {
            Image(systemName: "ellipsis.circle")
          }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize().disabled(state.busy)
        }
      }.padding(.leading, 84).padding(.trailing, 20).frame(height: 56).background(panel)
      rule.frame(height: 1)
      if state.benchmark {
        BenchPane()
      } else if let p = state.plan {
        HStack(spacing: 0) {
          sidebar(p).frame(width: 282).background(panel)
          rule.frame(width: 1)
          VStack(spacing: 0) {
            plot(p).padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 16)
            rule.frame(height: 1)
            tensors(p)
          }
        }
        rule.frame(height: 1)
        HStack(spacing: 9) {
          Image(systemName: state.result == nil ? "cpu" : "checkmark.circle.fill").foregroundStyle(
            mint)
          if state.busy {
            ProgressView(value: state.progress).frame(width: 145).tint(mint)
            Text(state.progress.formatted(.percent.precision(.fractionLength(0))))
          }
          Text(state.status.isEmpty ? "Gradus  /  Faber  /  Metal" : state.status).lineLimit(1)
            .truncationMode(.middle)
          if let url = state.result {
            Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
              .buttonStyle(.link).foregroundStyle(mint)
          }
          Spacer()
          Text(MTLCreateSystemDefaultDevice()?.name ?? "Metal unavailable")
        }.font(.system(size: 11, weight: .medium)).foregroundStyle(dim).padding(.horizontal, 20)
          .frame(height: 34).background(panel)
      } else {
        Spacer()
        ContentUnavailableView {
          Label("Open a SafeTensors file", systemImage: "square.stack.3d.up")
        } description: {
          Text("Drop F32, F16 or BF16 weights here to begin.")
        } actions: {
          Button("Open sample") { state.demo() }
        }
        Spacer()
      }
    }
    .background(baseColor).ignoresSafeArea(.container, edges: .top)
    .tint(mint)
    .dropDestination(for: URL.self) { urls, _ in
      guard !state.busy, let url = urls.first else { return false }
      if state.benchmark {
        guard !lab.locked else { return false }
        lab.add(urls)
      } else {
        state.open(url)
      }
      return true
    } isTargeted: {
      dropping = $0
    }
    .overlay {
      if dropping {
        RoundedRectangle(cornerRadius: 18).stroke(mint, lineWidth: 3).background(mint.opacity(0.08))
          .allowsHitTesting(false)
      }
    }
  }

  func sidebar(_ p: Plan) -> some View {
    let r = p.recipe
    let savings = 1 - Double(p.size) / Double(p.model.size)
    let types = Set(p.model.tensors.map(\.dtype)).sorted().joined(separator: " · ")
    return VStack(alignment: .leading, spacing: 0) {
      Caption("Source").padding(.bottom, 12)
      HStack(spacing: 10) {
        Image(systemName: "square.stack.3d.up.fill").foregroundStyle(blue).font(.system(size: 21))
          .frame(width: 39, height: 41).background(blue.opacity(0.12), in: .rect(cornerRadius: 9))
        VStack(alignment: .leading, spacing: 4) {
          Text(p.model.title).font(.system(size: 14, weight: .semibold)).lineLimit(1)
            .truncationMode(.middle)
          Text("\(types)  ·  \(p.jobs.count) tensors").foregroundStyle(dim).font(.caption)
            .lineLimit(1)
        }
      }.help(p.model.url.path)
      rule.frame(height: 1).padding(.vertical, 19)
      VStack(alignment: .leading, spacing: 8) {
        Caption("Quantization")
        Choice(values: Mode.allCases, selection: $state.recipe.mode) { $0.title }
        if r.affine {
          Text("Weight precision").padding(.top, 5)
          Choice(values: [4, 6, 8], selection: $state.recipe.precision) { "\($0)-bit" }
          Text("Group size").padding(.top, 5)
          Choice(values: [32, 64, 128], selection: $state.recipe.groupSize) { String($0) }
          Text("Scale format").padding(.top, 5)
          Choice(values: ["BF16", "F16", "F32"], selection: $state.recipe.scaleType) { $0 }
        } else {
          Text("4-bit floating point").font(.headline).padding(.top, 8)
          Text(
            r.mode == .mxfp4
              ? "Each group of 32 weights shares a power-of-two scale."
              : "Each group of 16 weights has an FP8 scale. A global scale covers the entire matrix."
          ).font(.callout).foregroundStyle(dim).fixedSize(horizontal: false, vertical: true)
          HStack {
            Text("Scale format")
            Spacer()
            Text(r.scale).monospaced()
          }.font(.caption).foregroundStyle(dim)
        }
        rule.frame(height: 1).padding(.vertical, 5)
        Toggle("Quantize embeddings", isOn: $state.recipe.embeddings)
        Toggle("Quantize output head", isOn: $state.recipe.head)
      }.toggleStyle(.switch).controlSize(.small).disabled(state.busy || state.loading)
      Spacer(minLength: 13)
      HStack {
        Caption("Output size")
        Spacer()
        if savings > 0 {
          Text(String(format: "−%.1f%%", savings * 100)).foregroundStyle(mint).font(
            .system(size: 13, weight: .semibold))
        }
      }
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(p.model.size.bytesText).foregroundStyle(dim)
        Image(systemName: "arrow.right").font(.caption).foregroundStyle(dim)
        Text(p.size.bytesText).font(.system(size: 23, weight: .semibold, design: .rounded))
      }.padding(.top, 5)
      GeometryReader { geo in
        ZStack(alignment: .leading) {
          Capsule().fill(.white.opacity(0.12))
          Capsule().fill(mint).frame(width: geo.size.width * min(1, 1 - savings))
        }
      }.frame(height: 5).padding(.vertical, 10)
      Text("\(p.converted) quantized  ·  \(p.jobs.count-p.converted) copied").foregroundStyle(dim)
        .font(.caption)
      Button {
        if state.busy { state.cancel() } else { state.export() }
      } label: {
        Label(
          state.busy ? "Cancel export" : "Export SafeTensors…",
          systemImage: state.busy ? "stop.fill" : "square.and.arrow.down"
        )
        .font(.system(size: 13, weight: .bold)).foregroundStyle(baseColor).frame(
          maxWidth: .infinity
        ).frame(height: 39)
        .background(mint, in: .rect(cornerRadius: 9))
      }.buttonStyle(.plain).padding(.top, 15).disabled(p.converted == 0 || state.loading).opacity(
        p.converted == 0 ? 0.4 : 1)
    }.padding(20)
  }

  func plot(_ p: Plan) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Caption("Weight preview")
          Text(state.selected ?? "Select a tensor").font(.system(size: 17, weight: .semibold))
            .lineLimit(1).truncationMode(.middle).textSelection(.enabled)
        }
        Spacer()
        Choice(values: ["Distribution", "Values"], selection: $chart) { $0 }.frame(width: 178)
      }
      if let sample = state.sample {
        HStack(spacing: 17) {
          legend(state.current?.tensor.dtype ?? "Source", blue)
          legend(p.recipe.title, mint)
          Spacer()
          Text("RMSE  " + String(format: "%.6g", sample.rmse)).monospacedDigit().help(
            "Root mean square reconstruction error for this sample")
          Text(String(format: "%.2f bits/weight", p.recipe.bpw)).help(
            "Includes group parameters. Excludes file header and tensor-wide scales.")
        }.foregroundStyle(dim).font(.system(size: 12))
        Trace(sample: sample, values: chart == "Values", anchor: anchor)
          .frame(minHeight: 145, idealHeight: 195, maxHeight: 235)
        HStack {
          Text(
            chart == "Values"
              ? "Weights \(anchor)–\(anchor+95)"
              : "First \(sample.original.count.formatted()) weights  ·  96 bins, tails in outer bins"
          )
          Spacer()
          if chart == "Values" {
            Button {
              anchor = max(0, anchor - 96)
            } label: {
              Image(systemName: "chevron.left")
            }.disabled(anchor == 0)
            Button {
              anchor += 96
            } label: {
              Image(systemName: "chevron.right")
            }.disabled(anchor + 192 > sample.original.count)
          } else {
            Text("Reconstructed from packed weights")
          }
        }.font(.caption).foregroundStyle(dim).controlSize(.small).frame(height: 18)
      } else {
        ZStack {
          if let reason = state.current?.reason {
            Text(
              p.converted == 0
                ? "No eligible weights. Try a smaller group or another file."
                : "Copied unchanged  ·  \(reason)"
            ).foregroundStyle(dim)
          } else if let issue = state.previewIssue {
            Text(issue).foregroundStyle(.orange).lineLimit(4)
          } else {
            ProgressView().controlSize(.small)
          }
        }.frame(maxWidth: .infinity, minHeight: 200, idealHeight: 250, maxHeight: 290)
      }
    }.onChange(of: state.selected) { anchor = 0 }.onChange(of: state.plan?.model.url) { anchor = 0 }
  }
  func legend(_ name: String, _ color: Color) -> some View {
    HStack(spacing: 6) {
      Circle().fill(color).frame(width: 8, height: 8)
      Text(name)
    }
  }

  func tensors(_ p: Plan) -> some View {
    let jobs = p.jobs.filter {
      (!onlyEligible || $0.reason == nil)
        && (state.search.isEmpty || $0.id.localizedCaseInsensitiveContains(state.search))
    }
    return VStack(spacing: 0) {
      HStack(spacing: 10) {
        Text("Tensors").font(.system(size: 16, weight: .semibold))
        Text(jobs.count.formatted()).font(.caption.monospacedDigit()).foregroundStyle(dim)
        Spacer()
        Toggle("Quantized only", isOn: $onlyEligible).toggleStyle(.checkbox).controlSize(.small)
        HStack {
          Image(systemName: "magnifyingglass").foregroundStyle(dim)
          TextField("Find a tensor", text: $state.search).textFieldStyle(.plain)
          if !state.search.isEmpty {
            Button {
              state.search = ""
            } label: {
              Image(systemName: "xmark.circle.fill")
            }.buttonStyle(.plain)
          }
        }.padding(.horizontal, 10).frame(width: 190, height: 28).background(
          .white.opacity(0.055), in: .rect(cornerRadius: 7))
      }.padding(.horizontal, 24).padding(.vertical, 13)
      HStack(spacing: 10) {
        Caption("Name").frame(maxWidth: .infinity, alignment: .leading)
        Caption("Shape").frame(width: 112, alignment: .leading)
        Caption("Action").frame(width: 87, alignment: .leading)
        Caption("Input").frame(width: 75, alignment: .trailing)
        Caption("Output").frame(width: 75, alignment: .trailing)
      }.padding(.horizontal, 24).frame(height: 29).background(panel)
      ScrollView {
        LazyVStack(spacing: 0) {
          ForEach(jobs) { j in
            tensorRow(j, p)
          }
          if jobs.isEmpty { Text("No matching tensors").foregroundStyle(dim).padding() }
        }
      }.frame(minHeight: 100)
    }.onChange(of: p.model.url) { onlyEligible = false }
  }

  func tensorRow(_ j: Job, _ p: Plan) -> some View {
    let selected = j.id == state.selected
    let action: String = j.reason == nil ? p.recipe.title : "Copy"
    let ink: Color = j.reason == nil ? mint : dim
    return Button {
      state.selected = j.id
    } label: {
      HStack(spacing: 10) {
        Text(j.id).font(.system(size: 12, design: .monospaced)).lineLimit(1).truncationMode(.middle)
          .frame(maxWidth: .infinity, alignment: .leading)
        Text(j.tensor.dimensions).frame(width: 112, alignment: .leading).foregroundStyle(dim)
        Text(action).foregroundStyle(ink).frame(width: 87, alignment: .leading)
        Text(j.tensor.length.bytesText).frame(width: 75, alignment: .trailing).foregroundStyle(dim)
        Text(j.bytes.bytesText).frame(width: 75, alignment: .trailing)
      }.lineLimit(1).font(.system(size: 12)).monospacedDigit().padding(.horizontal, 24).frame(
        height: 33
      )
      .background(selected ? blue.opacity(0.16) : .clear)
      .overlay(alignment: .leading) { if selected { Rectangle().fill(blue).frame(width: 3) } }
      .overlay(alignment: .bottom) { rule.frame(height: 0.5) }.contentShape(Rectangle())
    }.buttonStyle(.plain).help(
      j.id + "  ·  " + j.tensor.dtype + "  ·  " + (j.reason ?? p.recipe.title))
  }
}
