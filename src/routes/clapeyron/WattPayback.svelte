<script>
	import '#lib/styles/widget.scss';

	let preset = $state('cornwall'); // 'cornwall' (дорогой привозной уголь) | 'midlands' (дешёвый местный уголь)
	let horsePower = $state(30); // Мощность машины в л.с. (10..80)
	let years = $state(10); // Горизонт расчёта (1..25 лет) — масштабирует график в реальном времени

	const coalPriceFactor = $derived(preset === 'cornwall' ? 1.0 : 0.42);

	// Капитальные затраты шахтовладельца на отливку деталей у Уилкинсона и сборку (без роялти Уатту)
	const buildCost = $derived(Math.round(350 + horsePower * 22));

	// Ежегодные затраты на уголь у старой машины Ньюкомена (£/год)
	const newcomenCoalPerYear = $derived(Math.round(horsePower * 48 * coalPriceFactor));

	// Ежегодные затраты на уголь у машины Уатта (в 4 раза меньше)
	const wattCoalPerYear = $derived(Math.round(newcomenCoalPerYear * 0.25));

	// Ежегодная экономия угля (£/год) и подписка Boulton & Watt (1/3 от экономии)
	const annualSavings = $derived(newcomenCoalPerYear - wattCoalPerYear);
	const royaltyPerYear = $derived(Math.round(annualSavings / 3));

	// Совокупные расходы владельца рудника и доход Boulton & Watt за выбранный срок
	const ownerTotalWatt = $derived(buildCost + (wattCoalPerYear + royaltyPerYear) * years);
	const ownerTotalNewcomen = $derived(newcomenCoalPerYear * years);
	const ownerNetGain = $derived(ownerTotalNewcomen - ownerTotalWatt);
	const bwRevenue = $derived(royaltyPerYear * years);

	// Точка окупаемости вложений в новую машину (в годах)
	const netAnnualGainForOwner = $derived(annualSavings - royaltyPerYear);
	const paybackYearsNum = $derived(
		netAnnualGainForOwner > 0 ? buildCost / netAnnualGainForOwner : Infinity
	);
	const paybackYears = $derived(
		Number.isFinite(paybackYearsNum) ? paybackYearsNum.toFixed(1) : '∞'
	);

	// Динамическое масштабирование осей под выбранный срок `years`
	// Потолок оси Y — максимум из расходов Ньюкомена и Уатта на правом краю графика (+12% запаса)
	const maxSpend = $derived(Math.max(ownerTotalNewcomen, ownerTotalWatt, buildCost * 1.2) * 1.12);

	const mapX = (yr) => 56 + (yr / years) * 226;
	const mapY = (val) => 216 - (val / maxSpend) * 168;

	const newcomenPath = $derived(
		`M ${mapX(0).toFixed(1)} ${mapY(0).toFixed(1)} L ${mapX(years).toFixed(1)} ${mapY(ownerTotalNewcomen).toFixed(1)}`
	);

	const wattOwnerPath = $derived(
		`M ${mapX(0).toFixed(1)} ${mapY(buildCost).toFixed(1)} L ${mapX(years).toFixed(1)} ${mapY(ownerTotalWatt).toFixed(1)}`
	);

	const bwRoyaltyPath = $derived(
		`M ${mapX(0).toFixed(1)} ${mapY(0).toFixed(1)} L ${mapX(years).toFixed(1)} ${mapY(bwRevenue).toFixed(1)}`
	);

	// Координаты точки пересечения (окупаемости), если она попадает в текущий масштаб `years`
	const showCross = $derived(paybackYearsNum <= years);
	const crossX = $derived(showCross ? mapX(paybackYearsNum) : 0);
	const crossY = $derived(showCross ? mapY(newcomenCoalPerYear * paybackYearsNum) : 0);

	// Подписи промежуточных делений на осях X и Y
	const midYearLabel = $derived(years === 1 ? '0.5' : Math.round(years / 2).toString());
	const midSpendLabel = $derived(Math.round(maxSpend / 2).toLocaleString('ru-RU'));
	const topSpendLabel = $derived(Math.round(maxSpend).toLocaleString('ru-RU'));
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={preset === 'cornwall'}
				onclick={() => (preset = 'cornwall')}
			>
				Рудник в Корнуолле (дорогой уголь)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={preset === 'midlands'}
				onclick={() => (preset = 'midlands')}
			>
				Фабрика у шахт (дешёвый уголь)
			</button>
		</div>

		<div class="z-widget-group">
			<label class="z-widget-slider-label">
				Мощность: <b>{horsePower} л.с.</b>
				<input type="range" min="10" max="80" step="5" bind:value={horsePower} />
			</label>
			<label class="z-widget-slider-label">
				Горизонт: <b>{years} {years === 1 ? 'год' : years < 5 ? 'года' : 'лет'}</b>
				<input type="range" min="1" max="25" step="1" bind:value={years} />
			</label>
		</div>
	</div>

	<div class="z-widget-stage split-2">
		<!-- Левая панель: график накопленных расходов и роялти в масштабе выбранного горизонта -->
		<svg class="z-widget-svg" viewBox="0 0 310 265" aria-label="График окупаемости паровой машины Уатта">
			<!-- Вспомогательная сетка -->
			<line x1="56" y1="132" x2="282" y2="132" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<line x1="56" y1="48" x2="282" y2="48" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<line x1="169" y1="44" x2="169" y2="216" stroke="var(--w-border-control)" stroke-dasharray="3 3" />

			<!-- Оси -->
			<line x1="56" y1="216" x2="286" y2="216" stroke="var(--w-text-dim)" stroke-width="1.5" />
			<line x1="56" y1="216" x2="56" y2="38" stroke="var(--w-text-dim)" stroke-width="1.5" />

			<!-- Деления оси X (годы) -->
			<text x="56" y="229" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.5">0</text>
			<text x="169" y="229" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.5">{midYearLabel}</text>
			<text x="282" y="229" text-anchor="middle" fill="var(--w-text-main)" font-size="8.5" font-weight="600">
				{years} г.
			</text>

			<!-- Деления оси Y (фунты) -->
			<text x="51" y="219" text-anchor="end" fill="var(--w-text-dim)" font-size="8">0</text>
			<text x="51" y="135" text-anchor="end" fill="var(--w-text-dim)" font-size="8">{midSpendLabel}</text>
			<text x="51" y="51" text-anchor="end" fill="var(--w-text-dim)" font-size="8">{topSpendLabel}</text>

			<text x="170" y="246" text-anchor="middle" fill="var(--w-text-muted)" font-size="9.5">
				Годы работы машины (масштаб: 0–{years} лет) →
			</text>
			<text
				x="14"
				y="128"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="9.5"
				transform="rotate(-90 14 128)"
			>
				Накопленные суммы (£) →
			</text>

			<!-- Кривая 1: Расходы на старую машину Ньюкомена -->
			<path d={newcomenPath} fill="none" stroke="var(--w-accent-err)" stroke-width="2.5" />

			<!-- Кривая 2: Расходы владельца с машиной Уатта (сборка + уголь + 1/3 экономии) -->
			<path d={wattOwnerPath} fill="none" stroke="var(--w-accent-cold)" stroke-width="2.5" />

			<!-- Кривая 3: Накопленный доход Boulton & Watt (подписка) -->
			<path
				d={bwRoyaltyPath}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.2"
				stroke-dasharray="5 3"
			/>

			<!-- Точка окупаемости -->
			{#if showCross}
				<circle
					cx={crossX}
					cy={crossY}
					r="5.5"
					fill="var(--w-text-main)"
					stroke="var(--w-accent-cold)"
					stroke-width="2.2"
				/>
				<text
					x={Math.min(205, Math.max(66, crossX - 18))}
					y={Math.max(46, crossY - 11)}
					fill="var(--w-text-main)"
					font-size="9"
					font-weight="600"
				>
					Окупаемость: {paybackYears} г.
				</text>
			{/if}

			<!-- Легенда вверху -->
			<g font-size="8.2">
				<line x1="62" y1="14" x2="76" y2="14" stroke="var(--w-accent-err)" stroke-width="2.2" />
				<text x="80" y="17" fill="#fca5a5">Ньюкомен (уголь)</text>

				<line x1="168" y1="14" x2="182" y2="14" stroke="var(--w-accent-cold)" stroke-width="2.2" />
				<text x="186" y="17" fill="var(--w-accent-cold)">Уатт (всё включено)</text>

				<line
					x1="62"
					y1="27"
					x2="76"
					y2="27"
					stroke="var(--w-accent)"
					stroke-width="2"
					stroke-dasharray="4 2"
				/>
				<text x="80" y="30" fill="var(--w-accent)">Выручка Boulton & Watt (1/3 экономии)</text>
			</g>
		</svg>

		<!-- Правая панель: бухгалтерия сделки -->
		<svg class="z-widget-svg" viewBox="0 0 300 265" aria-label="Бухгалтерия сделки Boulton and Watt">
			<text x="150" y="32" text-anchor="middle" fill="var(--w-text-main)" font-size="11" font-weight="600">
				Бухгалтерия за {years} {years === 1 ? 'год' : years < 5 ? 'года' : 'лет'}
			</text>

			<!-- Блок 1: Стартовый барьер -->
			<rect
				x="26"
				y="46"
				width="248"
				height="54"
				rx="6"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>
			<text x="38" y="65" fill="var(--w-text-muted)" font-size="9.5">
				Плата за патент при покупке: <tspan fill="var(--w-accent)" font-weight="700">0 £</tspan>
			</text>
			<text x="38" y="82" fill="var(--w-text-muted)" font-size="9.5">
				Отливка деталей (Уилкинсон) и сборка: <tspan fill="var(--w-text-main)" font-weight="600">{buildCost} £</tspan>
			</text>

			<!-- Блок 2: Баланс заказчика -->
			<rect
				x="26"
				y="110"
				width="248"
				height="68"
				rx="6"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>
			<text x="38" y="129" fill="var(--w-text-muted)" font-size="9.5">
				Уголь на машине Ньюкомена: <tspan fill="#fca5a5" font-weight="600">{ownerTotalNewcomen} £</tspan>
			</text>
			<text x="38" y="146" fill="var(--w-text-muted)" font-size="9.5">
				Все расходы с машиной Уатта: <tspan fill="var(--w-accent-cold)" font-weight="600">{ownerTotalWatt} £</tspan>
			</text>
			<text x="38" y="164" fill="var(--w-text-muted)" font-size="9.5">
				Чистая выгода владельца:
				<tspan fill={ownerNetGain >= 0 ? 'var(--w-accent)' : '#fca5a5'} font-weight="700">
					{ownerNetGain >= 0 ? `+${ownerNetGain} £` : `${ownerNetGain} £`}
				</tspan>
			</text>

			<!-- Блок 3: Доход Уатта и Болтона -->
			<rect
				x="26"
				y="188"
				width="248"
				height="54"
				rx="6"
				fill="rgba(245, 158, 11, 0.12)"
				stroke="var(--w-accent)"
			/>
			<text x="38" y="207" fill="var(--w-text-main)" font-size="9.5">
				Подписка Boulton & Watt: <tspan fill="var(--w-accent)" font-weight="700">{royaltyPerYear} £ / год</tspan>
			</text>
			<text x="38" y="225" fill="var(--w-text-main)" font-size="9.5">
				Итоговый доход от «подписки»: <tspan fill="var(--w-accent)" font-weight="700">{bwRevenue} £</tspan>
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Срок окупаемости для заказчика: {paybackYears} г.</b>
			{preset === 'cornwall'
				? ' В Корнуолле уголь привозили морем, поэтому экономия в 75% окупала машину за пару лет, а оставшиеся годы приносили сверхприбыль и шахте, и Бирмингему.'
				: ' Рядом с угольными шахтами топливо стоило дёшево — там окупаемость растягивалась, поэтому Болтон и Уатт делали ставку именно на удалённые рудники.'}
		</div>
	</div>
</div>
