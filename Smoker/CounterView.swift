import SwiftUI

struct CounterView: View {
    @ObservedObject var viewModel: SmokeViewModel
    
    private var countColor: Color {
        guard viewModel.isDailyLimitEnabled else { return .primary }
        let count = viewModel.todayCount
        let limit = viewModel.dailyLimit
        guard limit > 0 else { return .primary }
        let percent = Double(count) / Double(limit)
        switch percent {
        case ..<0.7:
            return .green
        case 0.7...1.0:
            return .orange
        default:
            return .red
        }
    }
    
    var body: some View {
        VStack {
            Spacer()
            Text("\(viewModel.todayCount)")
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .foregroundColor(countColor)
                .contentTransition(.numericText(value: Double(viewModel.todayCount)))
                .animation(.easeInOut(duration: 0.3), value: viewModel.todayCount)
            Spacer()
            
            HStack(spacing: 16) {
                Button(action: {
                    viewModel.removeLastCigarette()
                }) {
                    HStack {
                        Image(systemName: "minus.circle.fill")
                        Text("Odebrat")
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                }
                .disabled(viewModel.allTimeCount == 0)
                .font(.system(.body, design: .rounded))
                .buttonStyle(.glassProminent)
                .tint(Color.red)
                .foregroundStyle(Color.white)
                
                Button(action: {
                    viewModel.addCigarette()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("Přidat")
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity)
                }
                .font(.system(.body, design: .rounded))
                .fontWeight(.bold)
                .buttonStyle(.glassProminent)
                .foregroundStyle(Color.white)
            }
            .padding()
        }
    }
}

#Preview {
    CounterView(viewModel: SmokeViewModel())
}
