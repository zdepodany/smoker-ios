import SwiftUI

struct CounterView: View {
    @ObservedObject var viewModel: SmokeViewModel
    
    var body: some View {
        VStack {
            Spacer()

            Text("\(viewModel.todayCount)")
                .font(.system(size: 80, weight: .bold, design: .rounded))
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

