<?php
/**
 * Server Info — Elysera
 *
 * Página 100% estática (nenhuma consulta a banco/config): os valores espelham
 * o que está configurado no servidor (data/stages.lua, config-overrides.lua,
 * vocations.xml, party.lua). Mudou regra lá, atualizar a tabela aqui.
 * Substitui o ots-info.php do MyAAC via COPY no quickstart/myaac/Dockerfile.
 */
defined('MYAAC') or die('Direct access not allowed!');
$title = 'Server Info';
?>
<link rel="stylesheet" href="/elysera-ui.css">
<!-- Estilo compartilhado das paginas custom: pages/elysera-ui.css (toda pagina nova usa ele) -->

<div class="si-wrap">

	<div class="si-note">The <b>5</b> <i>Inquisition Blessings</i> are free until level <b>50</b>.</div>

	<!-- ===================== SERVER RATES ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="#f5d97b"><path d="M12 2l2.9 6.3 6.9.8-5.1 4.7 1.4 6.8-6.1-3.5-6.1 3.5 1.4-6.8L2.2 9.1l6.9-.8z"/></svg>
			Server Rates
		</div>
		<div class="si-body">
			<div class="si-sub">Experience</div>
			<table class="si-table">
				<tr><th>From Level</th><th>To Level</th><th class="si-num">Multiplier</th></tr>
				<tr><td>1</td><td>8</td><td class="si-num si-mult">50x</td></tr>
				<tr><td>9</td><td>50</td><td class="si-num si-mult">80x</td></tr>
				<tr><td>51</td><td>100</td><td class="si-num si-mult">60x</td></tr>
				<tr><td>101</td><td>150</td><td class="si-num si-mult">40x</td></tr>
				<tr><td>151</td><td>200</td><td class="si-num si-mult">30x</td></tr>
				<tr><td>201</td><td>300</td><td class="si-num si-mult">15x</td></tr>
				<tr><td>301</td><td>400</td><td class="si-num si-mult">12x</td></tr>
				<tr><td>401</td><td>500</td><td class="si-num si-mult">10x</td></tr>
				<tr><td>501</td><td>600</td><td class="si-num si-mult">7x</td></tr>
				<tr><td>601</td><td>700</td><td class="si-num si-mult">6x</td></tr>
				<tr><td>701</td><td>800</td><td class="si-num si-mult">5x</td></tr>
				<tr><td>801</td><td>900</td><td class="si-num si-mult">4x</td></tr>
				<tr><td>901</td><td>1000</td><td class="si-num si-mult">3x</td></tr>
				<tr><td>1001</td><td>1200</td><td class="si-num si-mult">2x</td></tr>
				<tr><td>1201</td><td>1400</td><td class="si-num si-mult">1.5x</td></tr>
				<tr><td>1401</td><td>&infin;</td><td class="si-num si-mult">1.2x</td></tr>
			</table>

			<div class="si-cols" style="margin-top:12px">
				<div>
					<div class="si-sub">Skill</div>
					<table class="si-table">
						<tr><th>From Skill</th><th>To Skill</th><th class="si-num">Multiplier</th></tr>
						<tr><td>1</td><td>80</td><td class="si-num si-mult">10x</td></tr>
						<tr><td>81</td><td>100</td><td class="si-num si-mult">7x</td></tr>
						<tr><td>101</td><td>120</td><td class="si-num si-mult">4x</td></tr>
						<tr><td>121</td><td>&infin;</td><td class="si-num si-mult">2x</td></tr>
					</table>
				</div>
				<div>
					<div class="si-sub">Magic</div>
					<table class="si-table">
						<tr><th>From Magic</th><th>To Magic</th><th class="si-num">Multiplier</th></tr>
						<tr><td>0</td><td>80</td><td class="si-num si-mult">10x</td></tr>
						<tr><td>81</td><td>100</td><td class="si-num si-mult">7x</td></tr>
						<tr><td>101</td><td>120</td><td class="si-num si-mult">4x</td></tr>
						<tr><td>121</td><td>130</td><td class="si-num si-mult">3x</td></tr>
						<tr><td>131</td><td>&infin;</td><td class="si-num si-mult">2x</td></tr>
					</table>
				</div>
			</div>

			<table class="si-table" style="margin-top:12px">
				<tr><th style="width:35%">Loot</th><td class="si-mult">2.5x</td></tr>
				<tr><th>Bestiary</th><td class="si-mult">2x</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== PARTY BONUS ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="#f5d97b"><path d="M9 11a4 4 0 100-8 4 4 0 000 8zm6 1a3.5 3.5 0 100-7 3.5 3.5 0 000 7zM2 20c0-3.3 3.1-6 7-6s7 2.7 7 6v1H2v-1zm14.8 1c.1-.3.2-.7.2-1 0-1.9-.8-3.6-2.1-4.9.7-.2 1.4-.3 2.1-.3 3 0 5.5 2.1 5.5 4.7V21h-5.7z"/></svg>
			Party Bonus
		</div>
		<div class="si-body">
			<div class="si-note">Experience bonus based on party composition with different vocations.</div>
			<table class="si-table">
				<tr><th>Party Composition</th><th class="si-num">Bonus</th></tr>
				<tr><td>Party with <b>same</b> vocations</td><td class="si-num si-mult">+20%</td></tr>
				<tr><td>Party with <b>2 different</b> vocations</td><td class="si-num si-mult">+35%</td></tr>
				<tr><td>Party with <b>3 different</b> vocations</td><td class="si-num si-mult">+70%</td></tr>
				<tr><td>Party with <b>4 different</b> vocations</td><td class="si-num si-mult">+100%</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== STAMINA ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="none" stroke="#f5d97b" stroke-width="2"><rect x="2" y="7" width="18" height="10" rx="2"/><line x1="22" y1="10" x2="22" y2="14"/><rect x="5" y="10" width="8" height="4" fill="#f5d97b" stroke="none"/></svg>
			Stamina
		</div>
		<div class="si-body">
			<div class="si-sub">Stamina Effects</div>
			<table class="si-table">
				<tr><th>Stamina Range</th><th>Effect</th></tr>
				<tr><td class="si-cmd">42:00 ~ 39:00</td><td class="si-green">Bonus EXP (+50% of level rate)</td></tr>
				<tr><td class="si-cmd">38:59 ~ 14:00</td><td>Normal EXP (Level rate)</td></tr>
				<tr><td class="si-cmd">13:59 ~ 00:00</td><td class="si-orange">Reduced EXP (-50% of level rate)</td></tr>
				<tr><td class="si-cmd">08:00 ~ 00:00</td><td class="si-red">Creatures drop no loot</td></tr>
			</table>

			<div class="si-sub"><span class="si-orange">Orange Stamina</span> Regeneration</div>
			<table class="si-table">
				<tr><th>Condition</th><th class="si-num">Regeneration</th></tr>
				<tr><td><b>Every 3 minutes</b> offline or sleeping</td><td class="si-num">+1 minute</td></tr>
				<tr><td><b>Every 6 minutes</b> attacking a trainer</td><td class="si-num">+1 minute</td></tr>
				<tr><td><b>Every 3 minutes</b> in protection zone</td><td class="si-num">+1 minute</td></tr>
			</table>

			<div class="si-sub"><span class="si-green">Green Stamina</span> Regeneration</div>
			<table class="si-table">
				<tr><th>Condition</th><th class="si-num">Regeneration</th></tr>
				<tr><td><b>Every 6 minutes</b> offline or sleeping</td><td class="si-num">+1 minute</td></tr>
				<tr><td><b>Every 6 minutes</b> attacking a trainer</td><td class="si-num">+1 minute</td></tr>
				<tr><td><b>Every 5 minutes</b> in protection zone</td><td class="si-num">+1 minute</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== REGENERATION ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="#f5d97b"><path d="M12 21s-7.5-4.8-10-9.3C.4 8.6 2.3 5 5.7 5c2 0 3.5 1.1 4.3 2.6h4C14.8 6.1 16.3 5 18.3 5c3.4 0 5.3 3.6 3.7 6.7C19.5 16.2 12 21 12 21z"/></svg>
			Regeneration
		</div>
		<div class="si-body">
			<table class="si-table">
				<tr>
					<th rowspan="2">#</th>
					<th colspan="2" style="text-align:center">Common Vocation</th>
					<th colspan="2" style="text-align:center">Promoted Vocation</th>
				</tr>
				<tr>
					<th class="si-num">HP/each <b>4</b> sec.</th><th class="si-num">MP/each <b>4</b> sec.</th>
					<th class="si-num">HP/each <b>3</b> sec.</th><th class="si-num">MP/each <b>3</b> sec.</th>
				</tr>
				<tr><td><b>Knight</b></td><td class="si-num si-hp">20</td><td class="si-num si-mp">5</td><td class="si-num si-hp">20</td><td class="si-num si-mp">5</td></tr>
				<tr><td><b>Paladin</b></td><td class="si-num si-hp">10</td><td class="si-num si-mp">10</td><td class="si-num si-hp">10</td><td class="si-num si-mp">10</td></tr>
				<tr><td><b>Sorcerer</b></td><td class="si-num si-hp">5</td><td class="si-num si-mp">20</td><td class="si-num si-hp">5</td><td class="si-num si-mp">20</td></tr>
				<tr><td><b>Druid</b></td><td class="si-num si-hp">5</td><td class="si-num si-mp">20</td><td class="si-num si-hp">5</td><td class="si-num si-mp">20</td></tr>
				<tr><td><b>Monk</b></td><td class="si-num si-hp">8</td><td class="si-num si-mp">10</td><td class="si-num si-hp">8</td><td class="si-num si-mp">10</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== FRAGS ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="#f5d97b"><path d="M12 2C7 2 3 6 3 11c0 2.6 1.2 4.9 3 6.4V20a1 1 0 001 1h2v-2h2v2h2v-2h2v2h2a1 1 0 001-1v-2.6c1.8-1.5 3-3.8 3-6.4 0-5-4-9-9-9zM8.5 13A1.8 1.8 0 118.5 9.5 1.8 1.8 0 018.5 13zm7 0a1.8 1.8 0 110-3.5 1.8 1.8 0 010 3.5z"/></svg>
			Frags
		</div>
		<div class="si-body">
			<div class="si-note">Elysera is an <b>Open PvP</b> world: unjustified kills give you a skull.</div>
			<table class="si-table">
				<tr><th>Category</th><th class="si-num">Duration</th></tr>
				<tr><td>Frag</td><td class="si-num">12 hours</td></tr>
				<tr><td class="si-red">Red Skull</td><td class="si-num">5 days</td></tr>
				<tr><td><b>Black Skull</b></td><td class="si-num">14 days</td></tr>
			</table>
			<table class="si-table" style="margin-top:12px">
				<tr><th>Kills Required</th><th class="si-num">Daily</th><th class="si-num">Weekly</th><th class="si-num">Monthly</th></tr>
				<tr><td class="si-red">Red Skull</td><td class="si-num">7</td><td class="si-num">14</td><td class="si-num">21</td></tr>
				<tr><td><b>Black Skull</b></td><td class="si-num">14</td><td class="si-num">28</td><td class="si-num">42</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== HOUSES ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="#f5d97b"><path d="M12 3l9 8h-3v9h-4v-6H10v6H6v-9H3z"/></svg>
			Houses
		</div>
		<div class="si-body">
			<table class="si-table">
				<tr><td style="width:65%">Required level for house bidding</td><td class="si-num si-mult">300</td></tr>
				<tr><td>Bid duration <i>(auction time)</i></td><td class="si-num si-mult">2 days</td></tr>
				<tr><td>Rent payment interval</td><td class="si-num si-mult">7 days</td></tr>
			</table>
			<div class="si-note" style="margin-top:12px">Note: if you stay <span class="si-red">offline</span> for more than <b>7 days</b>, you will lose your house.</div>

			<div class="si-sub">House Commands</div>
			<table class="si-table">
				<tr><th style="width:22%">Command</th><th>Description</th></tr>
				<tr><td class="si-cmd">aleta sio</td><td>Opens the list of characters invited to enter your house</td></tr>
				<tr><td class="si-cmd">aleta som</td><td>Opens the list of co-owners of your house</td></tr>
				<tr><td class="si-cmd">aleta grav</td><td>Use while facing the door you want to grant access to and add the player to the list <i>(add "nickname")</i></td></tr>
				<tr><td class="si-cmd">alana sio "name"</td><td>Kicks a player out of your house</td></tr>
			</table>
		</div>
	</div>

	<!-- ===================== PLAYER COMMANDS ===================== -->
	<div class="si-panel">
		<div class="si-head">
			<svg viewBox="0 0 24 24" fill="none" stroke="#f5d97b" stroke-width="2.4" stroke-linecap="round"><polyline points="4 6 10 12 4 18"/><line x1="12" y1="18" x2="20" y2="18"/></svg>
			Player Commands
		</div>
		<div class="si-body">
			<table class="si-table">
				<tr><th style="width:22%">Command</th><th>Description</th></tr>
				<tr><td class="si-cmd">!b</td><td>Send a red message to all online guild members</td></tr>
				<tr><td class="si-cmd">!outfit</td><td>Change the outfit of all online guild members (5 minute cooldown)</td></tr>
				<tr><td class="si-cmd">!target</td><td>Mark a target with a yellow frame visible only to guild members</td></tr>
				<tr><td class="si-cmd">!carpet</td><td>Move the carpet below you in your character's direction</td></tr>
			</table>
		</div>
	</div>

</div>
