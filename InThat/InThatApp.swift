//
//  InThatApp.swift
//  InThat
//
//  Created by Matt Coleman on 6/3/26.
//

import SwiftUI

@main
struct InThatApp: App {
    @StateObject private var viewModel = ConverterViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView(viewModel: viewModel)
        }
    }
}
