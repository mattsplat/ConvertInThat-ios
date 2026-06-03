//
//  ContentView.swift
//  InThat
//
//  Created by Matt Coleman on 6/3/26.
//

import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: ConverterViewModel
    @State private var isScanning = false

    var body: some View {
        Group {
            if isScanning {
                PriceScannerView(viewModel: viewModel) {
                    isScanning = false
                }
            } else {
                ConverterView(viewModel: viewModel) {
                    isScanning = true
                }
            }
        }
    }
}

#Preview {
    ContentView(viewModel: ConverterViewModel())
}
