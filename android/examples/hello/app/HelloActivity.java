package kova.hello;

import android.app.Activity;
import android.os.Bundle;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

/** A name, a button, and a greeting that comes two seconds later. */
public final class HelloActivity extends Activity {
    EditText name; Button greet; TextView said;

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        LinearLayout all = new LinearLayout(this); all.setOrientation(LinearLayout.VERTICAL); all.setPadding(48, 240, 48, 48);
        all.addView(name = new EditText(this)); all.addView(greet = new Button(this)); all.addView(said = new TextView(this));
        name.setHint("Your name"); greet.setText("Greet"); said.setTextSize(32);
        greet.setOnClickListener(v -> said.postDelayed(() -> said.setText("Hello, " + name.getText() + "!"), 2000));
        setContentView(all);
    }
}
