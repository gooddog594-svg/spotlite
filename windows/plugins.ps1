# The catalogue is embedded data, never evaluated as user-supplied code.
$script:pluginKey = 'HKCU:\Software\NeedleZero\Plugins'
function Get-ThemeValue($name,$fallback) {
    try { return (Get-ItemPropertyValue -LiteralPath $script:pluginKey -Name $name -ErrorAction Stop) } catch { return $fallback }
}
function Set-ThemeValue($name,$value) {
    $null=New-Item -Path $script:pluginKey -Force
    $null=New-ItemProperty -LiteralPath $script:pluginKey -Name $name -Value $value -PropertyType String -Force
}
function Get-InstalledVersion($t) {
    $v=0; if ([int]::TryParse([string](Get-ThemeValue ('theme-'+$t.Id) '0'),[ref]$v) -and $v -gt 0) {return $v};return 0
}
function Apply-GlobalTheme {
    $bg='#121212';$fg='#f2f2f2';$ac='#1ed760'
    $active=[string](Get-ThemeValue 'active' '')
    foreach($t in $script:themeCatalog){if($active -ceq ($t.Id+':'+$t.Version) -and (Get-InstalledVersion $t) -eq $t.Version){$bg=$t.Background;$fg=$t.Foreground;$ac=$t.Accent;break}}
    $form.BackColor=[System.Drawing.ColorTranslator]::FromHtml($bg);$form.ForeColor=[System.Drawing.ColorTranslator]::FromHtml($fg)
    foreach($c in $form.Controls){$c.ForeColor=$form.ForeColor;if($c -is [System.Windows.Forms.Button]){$c.BackColor=$form.BackColor}}
    $hint.Visible=([string](Get-ThemeValue 'focus' '0') -cne '1')
    $heading.ForeColor=[System.Drawing.ColorTranslator]::FromHtml($ac)
}
function Show-Plugins {
    $script:pluginDialog=New-Object System.Windows.Forms.Form;$script:pluginDialog.Text='Global plugins | Appearance only';$script:pluginDialog.ClientSize=New-Object System.Drawing.Size(480,290);$script:pluginDialog.StartPosition='CenterParent';$script:pluginDialog.FormBorderStyle='FixedDialog';$script:pluginDialog.MaximizeBox=$false;$script:pluginDialog.MinimizeBox=$false
    $script:pluginList=New-Object System.Windows.Forms.ListBox;$script:pluginList.SetBounds(12,12,456,145);$script:pluginDialog.Controls.Add($script:pluginList)
    $script:pluginInfo=New-Object System.Windows.Forms.Label;$script:pluginInfo.SetBounds(12,164,456,25);$script:pluginDialog.Controls.Add($script:pluginInfo)
    $ops=@('Install / update','Enable','Disable','Uninstall');$script:pluginPluginButtons=@{}
    for($i=0;$i -lt $ops.Count;$i++){$b=New-Object System.Windows.Forms.Button;$b.Text=$ops[$i];$b.Tag=$i;$b.SetBounds((12+114*$i),194,110,35);$script:pluginDialog.Controls.Add($b);$script:pluginPluginButtons[$i]=$b}
    $script:pluginReload={
        $selected=$script:pluginList.SelectedIndex;$script:pluginList.Items.Clear();$active=[string](Get-ThemeValue 'active' '')
        foreach($t in $script:themeCatalog){$v=Get-InstalledVersion $t;$state=if($v -eq 0){'available'}elseif($v -lt $t.Version){'update available / disabled'}elseif($v -gt $t.Version){'newer installed / disabled'}elseif($active -ceq ($t.Id+':'+$t.Version)){'enabled'}else{'installed / disabled'};[void]$script:pluginList.Items.Add(($t.Name+' v'+$t.Version+' | '+$state))}
        if($script:pluginList.Items.Count -gt 0){$script:pluginList.SelectedIndex=[Math]::Max(0,[Math]::Min($selected,$script:pluginList.Items.Count-1))}
    }
    $script:pluginSelection={
        $i=$script:pluginList.SelectedIndex;if($i -lt 0){foreach($b in $script:pluginPluginButtons.Values){$b.Enabled=$false};return}
        $t=$script:themeCatalog[$i];$v=Get-InstalledVersion $t;$active=([string](Get-ThemeValue 'active' '') -ceq ($t.Id+':'+$t.Version)) -and $v -eq $t.Version
        $script:pluginPluginButtons[0].Enabled=($v -lt $t.Version);$script:pluginPluginButtons[1].Enabled=($v -eq $t.Version -and !$active);$script:pluginPluginButtons[2].Enabled=$active;$script:pluginPluginButtons[3].Enabled=($v -gt 0);$script:pluginInfo.Text='Permission: appearance only. No credentials or network.'
    }
    $script:pluginList.Add_SelectedIndexChanged($script:pluginSelection)
    $script:pluginClick={
        param($sender,$eventArgs)
        $i=$script:pluginList.SelectedIndex;if($i -lt 0){return};$t=$script:themeCatalog[$i];$v=Get-InstalledVersion $t
        try {
            $active=[string](Get-ThemeValue 'active' '');$isActiveTheme=$active.StartsWith($t.Id+':',[StringComparison]::Ordinal)
            switch([int]$sender.Tag){
                0 {if($v -ge $t.Version){return};if($isActiveTheme){Set-ThemeValue 'active' ''};Set-ThemeValue ('theme-'+$t.Id) ([string]$t.Version)}
                1 {if($v -ne $t.Version){return};if([System.Windows.Forms.MessageBox]::Show($script:pluginDialog,'Allow this theme to change Spotlite appearance only?','Plugin permission','YesNo','Question') -ne 'Yes'){return};Set-ThemeValue 'active' ($t.Id+':'+$t.Version)}
                2 {if($isActiveTheme){Set-ThemeValue 'active' ''}}
                3 {if($isActiveTheme){Set-ThemeValue 'active' ''};Set-ThemeValue ('theme-'+$t.Id) '0'}
            }
            & $script:pluginReload; & $script:pluginSelection
        } catch {$script:pluginInfo.Text='Could not save plugin settings.'}
    }
    foreach($b in $script:pluginPluginButtons.Values){$b.Add_Click($script:pluginClick)}
    $focus=New-Object System.Windows.Forms.CheckBox;$focus.Text='Distraction-Free (hide optional interface tips)';$focus.SetBounds(12,238,450,32);$focus.Checked=([string](Get-ThemeValue 'focus' '0') -ceq '1');$focus.Add_CheckedChanged({param($sender,$eventArgs) Set-ThemeValue 'focus' $(if($sender.Checked){'1'}else{'0'})});$script:pluginDialog.Controls.Add($focus)
    & $script:pluginReload; & $script:pluginSelection; [void]$script:pluginDialog.ShowDialog($form);$script:pluginDialog.Dispose();Apply-GlobalTheme
}
