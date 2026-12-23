//
//  OnboardingStepLayout+iOS.swift
//  HydroBar
//
//  La mise en page commune aux étapes de l'accueil iPhone : le titre, le
//  sous-titre et le bloc de l'étape.
//

#if os(iOS)
import SwiftUI

extension PhoneOnboardingView {
    static let stepInsets = (top: CGFloat(18), bottom: CGFloat(20))

    /// Mise en page commune aux six étapes : le titre en haut, au même
    /// endroit d'une étape à l'autre, et le bloc interactif au milieu de la
    /// place qui reste. Quand le contenu dépasse (Dynamic Type, clavier), les
    /// marges tombent à leur minimum et l'étape défile.
    /// `isDense` : une étape haute, aux marges et au titre un peu plus serrés
    /// pour tenir sans défiler.
    func stepLayout<Content: View>(title: String, subtitle: String, isDense: Bool = false,
                                   @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            iosHeader(title: title, subtitle: subtitle, isDense: isDense)
            Spacer(minLength: isDense ? 12 : 24)
            VStack(alignment: .leading, spacing: 22) {
                content()
            }
            Spacer(minLength: isDense ? 0 : 24)
        }
        .frame(minHeight: max(stepViewportHeight - Self.stepInsets.top - Self.stepInsets.bottom, 0),
               alignment: .topLeading)
    }

    private func iosHeader(title: String, subtitle: String, isDense: Bool) -> some View {
        let wrapped = Text(title)
            .font(BrandFonts.display(30, relativeTo: .largeTitle))
            .fixedSize(horizontal: false, vertical: true)
        return VStack(alignment: .leading, spacing: 8) {
            Group {
                if isDense {
                    // Une ligne à 27 points plutôt que deux à 30.
                    ViewThatFits(in: .horizontal) {
                        Text(title).font(BrandFonts.display(30, relativeTo: .largeTitle)).lineLimit(1)
                        Text(title).font(BrandFonts.display(27, relativeTo: .largeTitle)).lineLimit(1)
                        wrapped
                    }
                } else {
                    wrapped
                }
            }
            .accessibilityAddTraits(.isHeader)
            Text(subtitle)
                .font(BrandFonts.text(17, relativeTo: .body))
                .foregroundStyle(Brand.labelOnDark2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
#endif
