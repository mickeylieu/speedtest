import SwiftUI

struct ContentView: View {
    var body: some View {
        WebView()
            .ignoresSafeArea()
            // The worksheet paper is a light design, so the app stays light even on a
            // device set to dark mode — otherwise the status bar turns white on cream.
            .preferredColorScheme(.light)
            .background(Color("PaperBackground"))
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
