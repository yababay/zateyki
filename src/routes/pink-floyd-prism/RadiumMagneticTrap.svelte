<script>
	import '#lib/styles/widget.scss';

	let magnetOn = $state(true);
	let shield = $state('al'); // 'none' | 'paper' | 'al' | 'lead'

	const shields = [
		{ id: 'none', label: 'Без экрана', x: 0, w: 0, color: 'transparent', alphaStop: false, betaStop: false, gammaDim: 1 },
		{ id: 'paper', label: 'Бумага (0.1 мм)', x: 255, w: 4, color: '#e5e7eb', alphaStop: true, betaStop: false, gammaDim: 1 },
		{ id: 'al', label: 'Алюминий (3 мм)', x: 315, w: 10, color: '#94a3b8', alphaStop: true, betaStop: true, gammaDim: 0.96 },
		{ id: 'lead', label: 'Свинец (25 мм)', x: 385, w: 24, color: '#475569', alphaStop: true, betaStop: true, gammaDim: 0.35 }
	];

	const currentShield = $derived(shields.find((s) => s.id === shield) ?? shields[0]);

	// Конечные точки лучей в зависимости от магнита и экрана
	const alphaEnd = $derived.by(() => {
		if (currentShield.alphaStop) {
			return magnetOn ? { x: 255, y: 105 } : { x: 255, y: 125 };
		}
		return magnetOn ? { x: 472, y: 68 } : { x: 472, y: 121 };
	});

	const betaEnd = $derived.by(() => {
		if (currentShield.betaStop) {
			if (shield === 'paper') return magnetOn ? { x: 255, y: 152 } : { x: 255, y: 129 };
			return magnetOn ? { x: 315, y: 175 } : { x: 315, y: 129 };
		}
		return magnetOn ? { x: 472, y: 205 } : { x: 472, y: 129 };
	});

	const footerText = $derived.by(() => {
		if (!magnetOn && shield === 'none') {
			return 'Без магнита и экранов все три потока летят единым пучком и засвечивают фотопластинку в одной точке — отличить их невозможно.';
		}
		if (magnetOn && shield === 'paper') {
			return 'Магнитное поле разделяет заряды: тяжёлые α-частицы чуть отклоняются вверх (и застревают в обычной бумаге), лёгкие β-электроны круто уходят вниз, а γ-луч Виллара летит строго прямо.';
		}
		if (magnetOn && shield === 'al') {
			return 'Опыт Поля Виллара (1900): алюминиевая пластинка полностью гасит β-лучи, но на дальней фотопластинке строго напротив щели остаётся чёткий след от γ-излучения.';
		}
		if (shield === 'lead') {
			return 'Даже толстый слой свинца лишь ослабляет гамма-кванты Виллара: их энергия в сотни тысяч раз выше энергии фотонов видимого света.';
		}
		return 'Включите магнитное поле или поставьте экран, чтобы разделить «зоопарк» излучений радия.';
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Магнитное поле:</span>
			<button
				type="button"
				class="z-widget-btn"
				class:active={magnetOn}
				onclick={() => (magnetOn = !magnetOn)}
			>
				{magnetOn ? 'Включено (B ⊗)' : 'Выключено'}
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Экран:</span>
			{#each shields as s}
				<button
					type="button"
					class="z-widget-btn"
					class:active={shield === s.id}
					onclick={() => (shield = s.id)}
				>
					{s.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 235"
			aria-label="Схема опыта Поля Виллара 1900 года по открытию гамма-излучения радия"
		>
			<!-- Свинцовый коллиматор с солью радия слева -->
			<rect x="24" y="88" width="66" height="31" rx="3" fill="#334155" stroke="var(--w-border-control)" stroke-width="1.4" />
			<rect x="24" y="131" width="66" height="31" rx="3" fill="#334155" stroke="var(--w-border-control)" stroke-width="1.4" />
			<rect x="24" y="119" width="14" height="12" fill="#1e293b" />
			<!-- Крупинка радия -->
			<circle cx="44" cy="125" r="5" fill="#22c55e" />
			<text x="57" y="79" text-anchor="middle" fill="var(--w-text-main)" font-size="9" font-weight="600">
				Радий в свинце
			</text>

			<!-- Зона действия электромагнита -->
			<rect
				x="114"
				y="42"
				width="124"
				height="166"
				rx="8"
				fill={magnetOn ? 'rgba(56, 189, 248, 0.08)' : 'rgba(148, 163, 184, 0.04)'}
				stroke={magnetOn ? 'var(--w-accent-cold)' : 'var(--w-border-control)'}
				stroke-dasharray="4 3"
			/>
			<text
				x="176"
				y="34"
				text-anchor="middle"
				fill={magnetOn ? 'var(--w-accent-cold)' : 'var(--w-text-muted)'}
				font-size="8.8"
				font-weight="600"
			>
				{magnetOn ? 'Магнитное поле (от нас ⊗)' : 'Магнит выключен'}
			</text>

			<!-- Символы крестиков магнитного поля -->
			{#if magnetOn}
				<text x="142" y="64" fill="var(--w-accent-cold)" font-size="10" opacity="0.45">⊗</text>
				<text x="206" y="64" fill="var(--w-accent-cold)" font-size="10" opacity="0.45">⊗</text>
				<text x="142" y="196" fill="var(--w-accent-cold)" font-size="10" opacity="0.45">⊗</text>
				<text x="206" y="196" fill="var(--w-accent-cold)" font-size="10" opacity="0.45">⊗</text>
			{/if}

			<!-- Поглощающий экран (если выбран) -->
			{#if shield !== 'none'}
				<rect
					x={currentShield.x}
					y="48"
					width={currentShield.w}
					height="154"
					rx="2"
					fill={currentShield.color}
					stroke="var(--w-text-main)"
					stroke-width="1"
				/>
				<text
					x={currentShield.x + currentShield.w / 2}
					y="38"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="8.8"
					font-weight="600"
				>
					{currentShield.label}
				</text>
			{/if}

			<!-- Фотопластинка-детектор справа -->
			<rect x="472" y="42" width="12" height="166" rx="2" fill="#e7e2d6" stroke="var(--w-border-control)" stroke-width="1.5" />
			<text x="478" y="32" text-anchor="middle" fill="var(--w-text-main)" font-size="9" font-weight="600">
				Фотопластинка
			</text>

			<!-- 1. Альфа-лучи (тяжёлые положительные ядра гелия) -->
			<path
				d={magnetOn
					? `M 49 124 L 114 124 Q 185 120 ${alphaEnd.x} ${alphaEnd.y}`
					: `M 49 123 L ${alphaEnd.x} ${alphaEnd.y}`}
				fill="none"
				stroke="#f97316"
				stroke-width="3"
			/>
			{#if !currentShield.alphaStop}
				<circle cx="474" cy={alphaEnd.y} r="4" fill="#1c1917" />
				<text x="492" y={alphaEnd.y + 3} fill="#f97316" font-size="9" font-weight="700">
					α-лучи
				</text>
			{:else}
				<text x="248" y={alphaEnd.y - 7} text-anchor="end" fill="#f97316" font-size="8.5" font-weight="600">
					α остановлены
				</text>
			{/if}

			<!-- 2. Бета-лучи (быстрые отрицательные электроны) -->
			<path
				d={magnetOn
					? `M 49 126 L 114 126 Q 190 138 ${betaEnd.x} ${betaEnd.y}`
					: `M 49 127 L ${betaEnd.x} ${betaEnd.y}`}
				fill="none"
				stroke="#38bdf8"
				stroke-width="2.4"
				stroke-dasharray="5 2"
			/>
			{#if !currentShield.betaStop}
				<circle cx="474" cy={betaEnd.y} r="3.6" fill="#1c1917" />
				<text x="492" y={betaEnd.y + 3} fill="#38bdf8" font-size="9" font-weight="700">
					β-лучи
				</text>
			{:else}
				<text x={betaEnd.x - 6} y={betaEnd.y + 13} text-anchor="end" fill="#38bdf8" font-size="8.5" font-weight="600">
					β поглощены
				</text>
			{/if}

			<!-- 3. Гамма-лучи Поля Виллара (нейтральные сверхжёсткие фотоны) -->
			<line
				x1="49"
				y1="125"
				x2="472"
				y2="125"
				stroke="#a855f7"
				stroke-width="2.6"
				opacity={currentShield.gammaDim}
			/>
			<circle cx="474" cy="125" r={shield === 'lead' ? '2.4' : '4.2'} fill="#1c1917" opacity={currentShield.gammaDim} />
			<text x="492" y="124" fill="#c084fc" font-size="9.5" font-weight="700">
				γ-луч (Виллар)
			</text>
			<text x="492" y="135" fill="var(--w-text-muted)" font-size="8">
				не отклоняется!
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{footerText}
		</div>
	</div>
</div>
