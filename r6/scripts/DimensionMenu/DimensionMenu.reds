module DimensionMenu

public class DimensionMenuService extends ScriptableService {
    private let sessionReady: Bool;
    private let panel: wref<inkCanvas>;
    private let menuPage: Int32;
    private let selectedRow: Int32;
    private let xCoordinate: Int32;
    private let yCoordinate: Int32;
    private let activeLanguageFileName: String;
    private let activeLanguageName: String;
    private let languageStatusKey: String;

    private let mainHighlight: wref<inkRectangle>;
    private let titleLabel: wref<inkText>;
    private let mainLabel: wref<inkText>;
    private let settingsTitle: wref<inkText>;
    private let xHighlight: wref<inkRectangle>;
    private let xLabel: wref<inkText>;
    private let yHighlight: wref<inkRectangle>;
    private let yLabel: wref<inkText>;
    private let languageHighlight: wref<inkRectangle>;
    private let languageLabel: wref<inkText>;
    private let createLanguageHighlight: wref<inkRectangle>;
    private let createLanguageLabel: wref<inkText>;
    private let languageStatusLabel: wref<inkText>;

    private let isCoordinateInputOpen: Bool;
    private let inputCoordinateIsX: Bool;
    private let menuHud: wref<inkCompoundWidget>;
    private let coordinateInputPopup: ref<inkCanvas>;
    private let inputValueLabel: wref<inkText>;
    private let inputPromptLabel: wref<inkText>;
    private let inputErrorLabel: wref<inkText>;
    private let coordinateInputValue: String;
    private let inputHasNewDigits: Bool;

    private let heldAdjustmentKey: EInputKey;
    private let isAdjustmentKeyHeld: Bool;
    private let adjustmentHoldTicks: Int32;
    private let adjustmentTickProxy: ref<inkAnimProxy>;

    private cb func OnLoad() {
        let callbacks = GameInstance.GetCallbackSystem();
        callbacks.RegisterCallback(n"Session/Ready", this, n"OnSessionReady");
        callbacks.RegisterCallback(n"Session/BeforeEnd", this, n"OnSessionEnd");
        callbacks.RegisterCallback(n"Input/Key", this, n"OnToggleKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_F8));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Backspace));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Up));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Down));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Left));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Right));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_Enter));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_0));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_1));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_2));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_3));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_4));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_5));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_6));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_7));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_8));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_9));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad0));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad1));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad2));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad3));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad4));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad5));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad6));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad7));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad8));
        callbacks.RegisterCallback(n"Input/Key", this, n"OnMenuKey")
            .AddTarget(InputTarget.Key(EInputKey.IK_NumPad9));

        this.xCoordinate = 50;
        this.yCoordinate = 110;
        this.activeLanguageFileName = "@builtin-en";
        this.activeLanguageName = DimensionMenuGetLanguageName(this.activeLanguageFileName);
    }

    private cb func OnSessionReady(event: ref<GameSessionEvent>) {
        this.sessionReady = !event.IsPreGame();
    }

    private cb func OnSessionEnd(event: ref<GameSessionEvent>) {
        this.sessionReady = false;
        this.CloseCoordinateInput(false);
        this.StopAdjustmentRepeat();
        if IsDefined(this.adjustmentTickProxy) {
            this.adjustmentTickProxy.Stop();
            this.adjustmentTickProxy = null;
        }
        if IsDefined(this.panel) {
            let parent = this.panel.GetParentWidget() as inkCompoundWidget;
            if IsDefined(parent) {
                parent.RemoveChild(this.panel);
            }
            this.panel = null;
        }
        this.ClearPanelWidgets();
        this.menuPage = 0;
        this.selectedRow = 0;
    }

    private cb func OnToggleKey(event: ref<KeyInputEvent>) {
        if !this.sessionReady || !Equals(event.GetAction(), EInputAction.IACT_Press) {
            return;
        }

        if IsDefined(this.panel) && this.panel.IsVisible() {
            this.HideMenu();
            return;
        }

        let layer = GameInstance.GetInkSystem().GetLayer(n"inkHUDLayer");
        if !IsDefined(layer) {
            return;
        }
        let hud = layer.GetVirtualWindow();
        if !IsDefined(hud) {
            return;
        }
        this.menuHud = hud;

        if !IsDefined(this.panel) {
            let panel = this.CreatePanel();
            panel.Reparent(hud, -1);
            this.panel = panel;
            this.ClampCoordinatesToPanelBounds();
            this.StartAdjustmentRepeat();
        }

        this.menuPage = 0;
        this.selectedRow = 0;
        this.UpdateMenuView();
        this.ApplyPanelPosition();
        this.panel.SetVisible(true);
    }

    private cb func OnMenuKey(event: ref<KeyInputEvent>) {
        if !this.sessionReady {
            return;
        }

        if Equals(event.GetAction(), EInputAction.IACT_Release) {
            if this.isAdjustmentKeyHeld && Equals(event.GetKey(), this.heldAdjustmentKey) {
                this.StopAdjustmentRepeat();
            }
            return;
        }

        if !Equals(event.GetAction(), EInputAction.IACT_Press) ||
            !IsDefined(this.panel) || !this.panel.IsVisible() {
            return;
        }

        if this.isCoordinateInputOpen {
            if Equals(event.GetKey(), EInputKey.IK_Backspace) {
                this.CloseCoordinateInput(true);
                return;
            }
            if Equals(event.GetKey(), EInputKey.IK_Enter) {
                this.ConfirmCoordinateInput();
                return;
            }
            let digit = this.GetDigitForKey(event.GetKey());
            if digit >= 0 {
                this.AppendCoordinateDigit(digit);
            }
            return;
        }

        if Equals(event.GetKey(), EInputKey.IK_Backspace) {
            if this.menuPage == 0 {
                this.HideMenu();
            } else {
                this.menuPage = 0;
                this.selectedRow = 0;
                this.UpdateMenuView();
            }
            return;
        }

        if Equals(event.GetKey(), EInputKey.IK_Up) {
            this.StopAdjustmentRepeat();
            this.selectedRow = Max(this.selectedRow - 1, 0);
            this.UpdateMenuView();
            return;
        }

        if Equals(event.GetKey(), EInputKey.IK_Down) {
            this.StopAdjustmentRepeat();
            let lastRow = this.menuPage == 0 ? 0 : 3;
            this.selectedRow = Min(this.selectedRow + 1, lastRow);
            this.UpdateMenuView();
            return;
        }

        if Equals(event.GetKey(), EInputKey.IK_Left) || Equals(event.GetKey(), EInputKey.IK_Right) {
            if this.menuPage == 1 {
                let delta: Int32 = Equals(event.GetKey(), EInputKey.IK_Right) ? 1 : -1;
                if this.selectedRow == 2 {
                    this.StopAdjustmentRepeat();
                    this.ChangeLanguage(delta);
                    return;
                }
                if this.selectedRow > 2 {
                    this.StopAdjustmentRepeat();
                    return;
                }
                if !this.isAdjustmentKeyHeld || NotEquals(this.heldAdjustmentKey, event.GetKey()) {
                    this.heldAdjustmentKey = event.GetKey();
                    this.isAdjustmentKeyHeld = true;
                    this.adjustmentHoldTicks = 0;
                    this.AdjustSelectedCoordinate(delta);
                }
            }
            return;
        }

        if Equals(event.GetKey(), EInputKey.IK_Enter) {
            if this.menuPage == 0 {
                this.menuPage = 1;
                this.selectedRow = 0;
                this.UpdateMenuView();
                return;
            }

            if this.selectedRow == 0 {
                this.OpenCoordinateInput(true);
            } else if this.selectedRow == 1 {
                this.OpenCoordinateInput(false);
            } else if this.selectedRow == 2 {
                this.ChangeLanguage(1);
            } else if this.selectedRow == 3 {
                this.CreateLanguageTemplate();
            }
        }
    }

    private func HideMenu() {
        this.CloseCoordinateInput(false);
        this.StopAdjustmentRepeat();
        this.menuPage = 0;
        this.selectedRow = 0;
        this.UpdateMenuView();
        if IsDefined(this.panel) {
            this.panel.SetVisible(false);
        }
    }

    private func CreatePanel() -> ref<inkCanvas> {
        let panel = new inkCanvas();
        panel.SetName(n"DimensionMenuPanel");
        panel.SetInteractive(false);
        panel.SetAnchor(inkEAnchor.TopLeft);
        panel.SetAnchorPoint(0.0, 0.0);
        panel.SetMargin(44.0, 44.0, 0.0, 0.0);
        panel.SetFitToContent(false);
        panel.SetSize(480.0, 720.0);

        let background = new inkRectangle();
        background.SetAnchor(inkEAnchor.Fill);
        background.SetTintColor(new HDRColor(1.0, 1.0, 1.0, 1.0));
        background.SetOpacity(1.0);
        background.Reparent(panel, -1);

        this.titleLabel = this.CreateText(panel, this.GetLanguageText("menu.title"), 0.0, 0.0, 480.0, 112.0, 64);
        this.titleLabel.SetAnchor(inkEAnchor.TopCenter);
        this.titleLabel.SetAnchorPoint(0.5, 0.0);
        this.titleLabel.SetHorizontalAlignment(textHorizontalAlignment.Center);
        this.titleLabel.SetVerticalAlignment(textVerticalAlignment.Center);

        this.mainHighlight = this.CreateHighlight(panel, 170.0);
        this.mainLabel = this.CreateText(panel, this.GetLanguageText("menu.gui_settings"), 54.0, 170.0, 370.0, 58.0, 30);

        this.settingsTitle = this.CreateText(panel, this.GetLanguageText("settings.title"), 40.0, 130.0, 400.0, 48.0, 30);
        this.xHighlight = this.CreateHighlight(panel, 196.0);
        this.xLabel = this.CreateText(panel, "", 54.0, 196.0, 370.0, 58.0, 26);
        this.yHighlight = this.CreateHighlight(panel, 268.0);
        this.yLabel = this.CreateText(panel, "", 54.0, 268.0, 370.0, 58.0, 26);
        this.languageHighlight = this.CreateHighlight(panel, 340.0);
        this.languageLabel = this.CreateText(panel, "", 54.0, 340.0, 370.0, 58.0, 26);
        this.createLanguageHighlight = this.CreateHighlight(panel, 412.0);
        this.createLanguageLabel = this.CreateText(panel, "", 54.0, 412.0, 370.0, 58.0, 22);
        this.languageStatusLabel = this.CreateText(panel, "", 40.0, 490.0, 400.0, 40.0, 16);
        this.languageStatusLabel.SetVisible(false);

        this.UpdateMenuView();
        return panel;
    }

    private func CreateText(parent: ref<inkCanvas>, value: String, left: Float, top: Float, width: Float, height: Float, fontSize: Int32) -> ref<inkText> {
        let text = new inkText();
        text.SetAnchor(inkEAnchor.TopLeft);
        text.SetAnchorPoint(0.0, 0.0);
        text.SetFitToContent(false);
        text.SetSize(width, height);
        text.SetMargin(left, top, 0.0, 0.0);
        text.SetHorizontalAlignment(textHorizontalAlignment.Left);
        text.SetVerticalAlignment(textVerticalAlignment.Center);
        text.SetFontFamily("base\\gameplay\\gui\\fonts\\raj\\raj.inkfontfamily");
        text.SetFontStyle(n"Medium");
        text.SetFontSize(fontSize);
        text.SetTintColor(new HDRColor(0.0, 0.0, 0.0, 1.0));
        text.SetText(value);
        text.Reparent(parent, -1);
        return text;
    }

    private func CreateHighlight(parent: ref<inkCanvas>, top: Float) -> ref<inkRectangle> {
        let highlight = new inkRectangle();
        highlight.SetAnchor(inkEAnchor.TopLeft);
        highlight.SetAnchorPoint(0.0, 0.0);
        highlight.SetSize(424.0, 58.0);
        highlight.SetMargin(28.0, top, 0.0, 0.0);
        highlight.SetTintColor(new HDRColor(0.0, 0.0, 0.0, 1.0));
        highlight.SetVisible(false);
        highlight.Reparent(parent, -1);
        return highlight;
    }

    private func UpdateMenuView() {
        if !IsDefined(this.mainLabel) {
            return;
        }

        let onMainPage = this.menuPage == 0;
        this.titleLabel.SetText(this.GetLanguageText("menu.title"));
        this.mainLabel.SetText(this.GetLanguageText("menu.gui_settings"));
        this.settingsTitle.SetText(this.GetLanguageText("settings.title"));
        this.mainLabel.SetVisible(onMainPage);
        this.mainHighlight.SetVisible(onMainPage && this.selectedRow == 0);
        this.settingsTitle.SetVisible(!onMainPage);
        this.xLabel.SetVisible(!onMainPage);
        this.yLabel.SetVisible(!onMainPage);
        this.languageLabel.SetVisible(!onMainPage);
        this.createLanguageLabel.SetVisible(!onMainPage);
        this.xHighlight.SetVisible(!onMainPage && this.selectedRow == 0);
        this.yHighlight.SetVisible(!onMainPage && this.selectedRow == 1);
        this.languageHighlight.SetVisible(!onMainPage && this.selectedRow == 2);
        this.createLanguageHighlight.SetVisible(!onMainPage && this.selectedRow == 3);

        let xLabelText = this.GetLanguageText("settings.x_coordinate");
        let yLabelText = this.GetLanguageText("settings.y_coordinate");
        let languageLabelText = this.GetLanguageText("settings.language");
        this.xLabel.SetText(s"\(xLabelText) \(this.xCoordinate)");
        this.yLabel.SetText(s"\(yLabelText) \(this.yCoordinate)");
        this.languageLabel.SetText(s"\(languageLabelText) <\(this.activeLanguageName)>");
        this.createLanguageLabel.SetText(this.GetLanguageText("settings.create_language"));

        if UTF8StrLen(this.languageStatusKey) > 0 {
            this.languageStatusLabel.SetText(this.GetLanguageText(this.languageStatusKey));
            this.languageStatusLabel.SetVisible(!onMainPage);
        } else {
            this.languageStatusLabel.SetText("");
            this.languageStatusLabel.SetVisible(false);
        }

        this.mainLabel.SetTintColor(this.GetRowTextColor(onMainPage && this.selectedRow == 0));
        this.xLabel.SetTintColor(this.GetRowTextColor(!onMainPage && this.selectedRow == 0));
        this.yLabel.SetTintColor(this.GetRowTextColor(!onMainPage && this.selectedRow == 1));
        this.languageLabel.SetTintColor(this.GetRowTextColor(!onMainPage && this.selectedRow == 2));
        this.createLanguageLabel.SetTintColor(this.GetRowTextColor(!onMainPage && this.selectedRow == 3));
    }

    private func GetLanguageText(key: String) -> String {
        return DimensionMenuGetLanguageText(this.activeLanguageFileName, key);
    }

    private func ChangeLanguage(delta: Int32) {
        let languageCount = DimensionMenuGetLanguageCount();
        if languageCount <= 1 {
            return;
        }

        let currentIndex: Int32 = 0;
        let index: Int32 = 0;
        while index < languageCount {
            if Equals(DimensionMenuGetLanguageFileName(index), this.activeLanguageFileName) {
                currentIndex = index;
                break;
            }
            index += 1;
        }

        let nextIndex = currentIndex + delta;
        if nextIndex < 0 {
            nextIndex = languageCount - 1;
        } else if nextIndex >= languageCount {
            nextIndex = 0;
        }

        this.activeLanguageFileName = DimensionMenuGetLanguageFileName(nextIndex);
        this.activeLanguageName = DimensionMenuGetLanguageName(this.activeLanguageFileName);
        this.languageStatusKey = "";
        this.UpdateMenuView();
    }

    private func CreateLanguageTemplate() {
        this.languageStatusKey = DimensionMenuCreateLanguageTemplate();
        this.UpdateMenuView();
    }

    private func GetRowTextColor(isSelected: Bool) -> HDRColor {
        if isSelected {
            return new HDRColor(1.0, 1.0, 1.0, 1.0);
        }
        return new HDRColor(0.0, 0.0, 0.0, 1.0);
    }

    private func AdjustSelectedCoordinate(delta: Int32) {
        let isX = this.selectedRow == 0;
        let maximum = this.GetCoordinateMaximum(isX);
        if isX {
            this.xCoordinate = Max(Min(this.xCoordinate + delta, maximum), 0);
        } else {
            this.yCoordinate = Max(Min(this.yCoordinate + delta, maximum), 0);
        }
        this.ApplyPanelPosition();
        this.UpdateMenuView();
    }

    private func StartAdjustmentRepeat() {
        let tick = new inkAnimTextValueProgress();
        tick.SetStartProgress(0.0);
        tick.SetEndProgress(0.0);
        tick.SetDuration(1.0 / 60.0);

        let definition = new inkAnimDef();
        definition.AddInterpolator(tick);
        let options: inkAnimOptions;
        options.loopInfinite = true;
        options.loopType = inkanimLoopType.Cycle;

        this.adjustmentTickProxy = this.panel.PlayAnimationWithOptions(definition, options);
        this.adjustmentTickProxy.RegisterToCallback(
            inkanimEventType.OnStartLoop,
            this,
            n"OnAdjustmentRepeatTick"
        );
    }

    private cb func OnAdjustmentRepeatTick(anim: ref<inkAnimProxy>) {
        if !this.isAdjustmentKeyHeld || !this.sessionReady ||
            !IsDefined(this.panel) || !this.panel.IsVisible() ||
            this.menuPage != 1 || this.selectedRow > 1 || this.isCoordinateInputOpen {
            return;
        }

        this.adjustmentHoldTicks += 1;
        if this.adjustmentHoldTicks < 24 {
            return;
        }
        if (this.adjustmentHoldTicks - 24) % 3 != 0 {
            return;
        }

        let delta: Int32 = Equals(this.heldAdjustmentKey, EInputKey.IK_Right) ? 1 : -1;
        this.AdjustSelectedCoordinate(delta);
    }

    private func StopAdjustmentRepeat() {
        this.isAdjustmentKeyHeld = false;
        this.adjustmentHoldTicks = 0;
    }

    private func GetCoordinateMaximum(isX: Bool) -> Int32 {
        if !IsDefined(this.panel) {
            return 0;
        }
        let viewport = this.panel.GetParentWidget();
        if !IsDefined(viewport) {
            return 0;
        }
        if isX {
            return Max(Cast(viewport.GetWidth() - this.panel.GetWidth()), 0);
        }
        return Max(Cast(viewport.GetHeight() - this.panel.GetHeight()), 0);
    }

    private func ClampCoordinatesToPanelBounds() {
        this.xCoordinate = Max(Min(this.xCoordinate, this.GetCoordinateMaximum(true)), 0);
        this.yCoordinate = Max(Min(this.yCoordinate, this.GetCoordinateMaximum(false)), 0);
    }

    private func ApplyPanelPosition() {
        if IsDefined(this.panel) {
            this.panel.SetMargin(Cast(this.xCoordinate), Cast(this.yCoordinate), 0.0, 0.0);
        }
    }

    private func OpenCoordinateInput(isX: Bool) {
        this.StopAdjustmentRepeat();
        if !IsDefined(this.menuHud) {
            return;
        }

        this.inputCoordinateIsX = isX;
        let currentValue = isX ? this.xCoordinate : this.yCoordinate;
        this.coordinateInputValue = s"\(currentValue)";
        this.inputHasNewDigits = false;
        this.CreateCoordinateInputPopup();
        this.isCoordinateInputOpen = true;
    }

    private func ConfirmCoordinateInput() {
        let maximum = this.GetCoordinateMaximum(this.inputCoordinateIsX);
        if !this.IsValidCoordinate(this.coordinateInputValue, maximum) {
            this.inputErrorLabel.SetVisible(true);
            return;
        }

        let value = ParseInt32(this.coordinateInputValue);
        if this.inputCoordinateIsX {
            this.xCoordinate = value;
        } else {
            this.yCoordinate = value;
        }
        this.ApplyPanelPosition();
        this.CloseCoordinateInput(true);
        this.UpdateMenuView();
    }

    private func IsValidCoordinate(valueText: String, maximum: Int32) -> Bool {
        let length = UTF8StrLen(valueText);
        if length <= 0 || length > 8 {
            return false;
        }

        let index: Int32 = 0;
        while index < length {
            let character = UTF8StrMid(valueText, index, 1);
            if NotEquals(character, "0") && NotEquals(character, "1") &&
                NotEquals(character, "2") && NotEquals(character, "3") &&
                NotEquals(character, "4") && NotEquals(character, "5") &&
                NotEquals(character, "6") && NotEquals(character, "7") &&
                NotEquals(character, "8") && NotEquals(character, "9") {
                return false;
            }
            index += 1;
        }

        let value = ParseInt32(valueText);
        return value >= 0 && value <= maximum;
    }

    private func CreateCoordinateInputPopup() {
        let popup = new inkCanvas();
        popup.SetName(n"DimensionMenuCoordinatePopup");
        popup.SetInteractive(false);
        popup.SetAnchor(inkEAnchor.TopLeft);
        popup.SetAnchorPoint(0.0, 0.0);
        popup.SetFitToContent(false);
        popup.SetSize(this.menuHud.GetWidth(), this.menuHud.GetHeight());
        popup.Reparent(this.menuHud, -1);
        this.coordinateInputPopup = popup;

        let backdrop = new inkRectangle();
        backdrop.SetAnchor(inkEAnchor.Fill);
        backdrop.SetTintColor(new HDRColor(0.0, 0.0, 0.0, 1.0));
        backdrop.SetOpacity(0.45);
        backdrop.Reparent(popup, -1);

        let cardWidth: Float = 520.0;
        let cardHeight: Float = 220.0;
        let menuLeft = Cast(this.xCoordinate);
        let leftSpace = menuLeft - 24.0;
        let rightSideLeft = menuLeft + this.panel.GetWidth() + 24.0;
        let rightSpace = this.menuHud.GetWidth() - rightSideLeft - 24.0;
        let cardLeft: Float;
        if rightSpace >= leftSpace {
            cardLeft = rightSideLeft;
            cardWidth = rightSpace;
        } else {
            cardLeft = menuLeft - 24.0 - leftSpace;
            cardWidth = leftSpace;
        }
        if cardWidth > 520.0 {
            cardWidth = 520.0;
        }
        if cardWidth < 200.0 {
            cardWidth = 200.0;
            cardLeft = (this.menuHud.GetWidth() - cardWidth) / 2.0;
        }
        let cardTop = (this.menuHud.GetHeight() - cardHeight) / 2.0;
        let card = new inkRectangle();
        card.SetAnchor(inkEAnchor.TopLeft);
        card.SetAnchorPoint(0.0, 0.0);
        card.SetSize(cardWidth, cardHeight);
        card.SetMargin(cardLeft, cardTop, 0.0, 0.0);
        card.SetTintColor(new HDRColor(1.0, 1.0, 1.0, 1.0));
        card.Reparent(popup, -1);

        let promptFontSize: Int32 = 30;
        let valueFontSize: Int32 = 38;
        let errorFontSize: Int32 = 18;
        let horizontalPadding: Float = 24.0;
        if cardWidth < 360.0 {
            promptFontSize = 24;
            valueFontSize = 34;
            errorFontSize = 14;
            horizontalPadding = 16.0;
        }
        if cardWidth < 260.0 {
            promptFontSize = 18;
            valueFontSize = 30;
            errorFontSize = 12;
            horizontalPadding = 10.0;
        }

        this.inputPromptLabel = this.CreateText(
            popup,
            this.inputCoordinateIsX ? this.GetLanguageText("coordinate_input.set_x") : this.GetLanguageText("coordinate_input.set_y"),
            cardLeft + horizontalPadding,
            cardTop + 20.0,
            cardWidth - horizontalPadding * 2.0,
            48.0,
            promptFontSize
        );
        this.inputPromptLabel.SetHorizontalAlignment(textHorizontalAlignment.Center);

        this.inputValueLabel = this.CreateText(
            popup,
            this.coordinateInputValue,
            cardLeft + horizontalPadding,
            cardTop + 78.0,
            cardWidth - horizontalPadding * 2.0,
            54.0,
            valueFontSize
        );
        this.inputValueLabel.SetHorizontalAlignment(textHorizontalAlignment.Center);

        this.inputErrorLabel = this.CreateText(
            popup,
            this.GetLanguageText("coordinate_input.number_outside_bounds"),
            cardLeft + horizontalPadding,
            cardTop + 142.0,
            cardWidth - horizontalPadding * 2.0,
            30.0,
            errorFontSize
        );
        this.inputErrorLabel.SetHorizontalAlignment(textHorizontalAlignment.Center);
        this.inputErrorLabel.SetTintColor(new HDRColor(0.75, 0.05, 0.05, 1.0));
        this.inputErrorLabel.SetVisible(false);
    }

    private func AppendCoordinateDigit(digit: Int32) {
        if !this.inputHasNewDigits {
            this.coordinateInputValue = "";
            this.inputHasNewDigits = true;
        }
        if UTF8StrLen(this.coordinateInputValue) >= 8 {
            return;
        }
        this.coordinateInputValue += s"\(digit)";
        this.inputValueLabel.SetText(this.coordinateInputValue);
        this.inputErrorLabel.SetVisible(false);
    }

    private func GetDigitForKey(key: EInputKey) -> Int32 {
        switch key {
            case EInputKey.IK_0:
            case EInputKey.IK_NumPad0:
                return 0;
            case EInputKey.IK_1:
            case EInputKey.IK_NumPad1:
                return 1;
            case EInputKey.IK_2:
            case EInputKey.IK_NumPad2:
                return 2;
            case EInputKey.IK_3:
            case EInputKey.IK_NumPad3:
                return 3;
            case EInputKey.IK_4:
            case EInputKey.IK_NumPad4:
                return 4;
            case EInputKey.IK_5:
            case EInputKey.IK_NumPad5:
                return 5;
            case EInputKey.IK_6:
            case EInputKey.IK_NumPad6:
                return 6;
            case EInputKey.IK_7:
            case EInputKey.IK_NumPad7:
                return 7;
            case EInputKey.IK_8:
            case EInputKey.IK_NumPad8:
                return 8;
            case EInputKey.IK_9:
            case EInputKey.IK_NumPad9:
                return 9;
            default:
                return -1;
        }
        return -1;
    }

    private func CloseCoordinateInput(restoreFocus: Bool) {
        this.isCoordinateInputOpen = false;
        this.inputHasNewDigits = false;
        if IsDefined(this.coordinateInputPopup) {
            let parent = this.coordinateInputPopup.GetParentWidget() as inkCompoundWidget;
            if IsDefined(parent) {
                parent.RemoveChild(this.coordinateInputPopup);
            }
            this.coordinateInputPopup = null;
        }
        this.inputValueLabel = null;
        this.inputPromptLabel = null;
        this.inputErrorLabel = null;

    }

    private func ClearPanelWidgets() {
        this.mainHighlight = null;
        this.titleLabel = null;
        this.mainLabel = null;
        this.settingsTitle = null;
        this.xHighlight = null;
        this.xLabel = null;
        this.yHighlight = null;
        this.yLabel = null;
        this.languageHighlight = null;
        this.languageLabel = null;
        this.createLanguageHighlight = null;
        this.createLanguageLabel = null;
        this.languageStatusLabel = null;
        this.menuHud = null;
        this.inputValueLabel = null;
        this.inputPromptLabel = null;
        this.inputErrorLabel = null;
    }
}
