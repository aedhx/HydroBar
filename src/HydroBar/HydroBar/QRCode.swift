//
//  QRCode.swift
//  HydroBar
//
//  Le code QR de la fiche App Store sur la page « Et aussi » du Mac (spec
//  2026-12-21 § 2.2) : généré localement par Core Image, un pixel par module,
//  agrandi sans lissage. Décoratif pour VoiceOver : le lien est aussi un bouton.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

enum QRCode {
    /// Le code de `url`, un pixel par module ; `nil` si Core Image échoue.
    static func cgImage(for url: URL) -> CGImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(url.absoluteString.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        return CIContext().createCGImage(output, from: output.extent)
    }
}

struct QRCodeView: View {
    private let image: CGImage?
    private let side: CGFloat

    init(url: URL, side: CGFloat = 88) {
        image = QRCode.cgImage(for: url)
        self.side = side
    }

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .frame(width: side, height: side)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.white))
                .accessibilityHidden(true)
        }
    }
}
