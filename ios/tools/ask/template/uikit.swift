// What is asked, in a line
// cases: plain, other
import UIKit

final class Question: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let label = UILabel()
        label.text = Ask.name
        label.sizeToFit()
        label.center = view.center
        view.addSubview(label)
    }
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        Ask.say("safe area \(view.safeAreaInsets)")
    }
}
