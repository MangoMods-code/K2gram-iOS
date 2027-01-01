import Foundation
import UIKit
import K2Dust
import AsyncDisplayKit
import Display
import TelegramPresentationData

final class AuthorizationSequenceSplashControllerNode: ASDisplayNode {
    private let k2DustView = K2DustView(overContent: false)

    init(theme: PresentationTheme) {
        super.init()
        
        self.setViewBlock({
            return UITracingLayerView()
        })
        
        self.backgroundColor = theme.list.plainBackgroundColor
        self.view.addSubview(self.k2DustView)
        self.view.disablesInteractiveTransitionGestureRecognizer = true
    }
    
    func containerLayoutUpdated(_ layout: ContainerViewLayout, navigationBarHeight: CGFloat, transition: ContainedViewLayoutTransition) {
        self.k2DustView.frame = CGRect(origin: CGPoint(), size: layout.size)
    }
}
