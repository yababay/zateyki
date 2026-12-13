<script>
	import '#lib/styles/widget.scss';

	let process = $state('spontaneous'); // 'absorption' | 'stimulated' | 'spontaneous'
	let freqLevel = $state(2); // 1: ИК, 2: Видимый свет, 3: УФ / Рентген
	let triggerCount = $state(0);

	const freqs = [
		{
			id: 1,
			name: 'Инфракрасный (низкая ν)',
			color: '#ef4444',
			ratio: 'A₂₁ / B₂₁ ≈ 1 (спонтанно — редко)',
			lifetime: 'долгая задержка на E₂'
		},
		{
			id: 2,
			name: 'Видимый свет (средняя ν)',
			color: '#facc15',
			ratio: 'A₂₁ / B₂₁ ∝ ν³ (в ~100 раз выше)',
			lifetime: 'наносекунды (10⁻⁸ с)'
		},
		{
			id: 3,
			name: 'УФ и γ-диапазон (высокая ν)',
			color: '#a855f7',
			ratio: 'A₂₁ / B₂₁ ∝ ν³ (в ~10 000 раз выше!)',
			lifetime: 'мгновенный сброс кванта'
		}
	];

	const currentFreq = $derived(freqs.find((f) => f.id === freqLevel) ?? freqs[1]);

	const randomAngles = [-38, 42, -145, 130, -72, 24];
	const spontaneousAngle = $derived(randomAngles[triggerCount % randomAngles.length]);

	const footerInfo = $derived.by(() => {
		if (process === 'absorption') {
			return {
				title: 'Поглощение (коэффициент B₁₂)',
				text: 'Атом на нижнем уровне E₁ ловит пролетающий фотон с энергией hν = E₂ − E₁ и переходит в возбуждённое состояние E₂.'
			};
		}
		if (process === 'stimulated') {
			return {
				title: 'Вынужденное излучение (коэффициент B₂₁ — принцип лазера)',
				text: 'Пролетающий фотон «провоцирует» уже возбуждённый атом сбросить энергию: рождается второй фотон-близнец той же частоты, направления и фазы.'
			};
		}
		return {
			title: 'Спонтанное излучение (коэффициент A₂₁)',
			text: 'Без всякого внешнего воздействия атом в случайный момент сам падает на E₁ и выплёвывает фотон в случайном направлении. Отношение A₂₁ / B₂₁ растёт как куб частоты (ν³)!'
		};
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={process === 'absorption'}
				onclick={() => (process = 'absorption')}
			>
				1. Поглощение (B₁₂)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={process === 'stimulated'}
				onclick={() => (process = 'stimulated')}
			>
				2. Вынужденное (B₂₁)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={process === 'spontaneous'}
				onclick={() => {
					process = 'spontaneous';
					triggerCount += 1;
				}}
			>
				3. Спонтанное (A₂₁) 🎲
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Частота ν:</span>
			<input
				type="range"
				class="z-widget-slider"
				min="1"
				max="3"
				step="1"
				bind:value={freqLevel}
				aria-label="Частота фотона"
			/>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 220"
			aria-label="Три радиационных перехода в двухуровневом атоме по Эйнштейну (1916)"
		>
			<defs>
				<marker id="arrow-einstein" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
					<path d="M 0 1 L 10 5 L 0 9 z" fill={currentFreq.color} />
				</marker>
				<marker id="arrow-jump" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent)" />
				</marker>
			</defs>

			<!-- Индикатор выбранного диапазона частот сверху -->
			<text x="290" y="24" text-anchor="middle" fill={currentFreq.color} font-size="9.5" font-weight="600">
				{currentFreq.name} · {currentFreq.ratio}
			</text>

			<!-- Энергетические уровни E2 (верхний) и E1 (нижний) -->
			<line x1="160" y1="68" x2="420" y2="68" stroke="var(--w-text-main)" stroke-width="2.2" />
			<text x="148" y="72" text-anchor="end" fill="var(--w-text-main)" font-size="10" font-weight="700">
				E₂ (возбуждён)
			</text>

			<line x1="160" y1="162" x2="420" y2="162" stroke="var(--w-text-main)" stroke-width="2.2" />
			<text x="148" y="166" text-anchor="end" fill="var(--w-text-main)" font-size="10" font-weight="700">
				E₁ (основной)
			</text>

			<!-- Разность энергий hν -->
			<line x1="436" y1="72" x2="436" y2="158" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<text x="444" y="118" fill="var(--w-text-muted)" font-size="9">
				ΔE = hν
			</text>

			<!-- СЦЕНАРИЙ 1: ПОГЛОЩЕНИЕ (B12) -->
			{#if process === 'absorption'}
				<!-- Налетающий фотон слева -->
				<path
					d="M 42 125 Q 55 112 68 125 T 94 125 T 120 125 T 146 125 T 172 125 T 208 125"
					fill="none"
					stroke={currentFreq.color}
					stroke-width="2.4"
					marker-end="url(#arrow-einstein)"
				/>
				<text x="115" y="106" text-anchor="middle" fill={currentFreq.color} font-size="9" font-weight="600">
					Фотон hν (поглощён)
				</text>

				<!-- Электрон внизу и прыжок вверх -->
				<circle cx="290" cy="162" r="6" fill="var(--w-text-muted)" opacity="0.45" />
				<line
					x1="290"
					y1="152"
					x2="290"
					y2="80"
					stroke="var(--w-accent)"
					stroke-width="2.2"
					stroke-dasharray="4 3"
					marker-end="url(#arrow-jump)"
				/>
				<circle cx="290" cy="68" r="7.5" fill="var(--w-accent)" />
				<text x="306" y="118" fill="var(--w-accent)" font-size="9.5" font-weight="700">
					B₁₂: прыжок вверх
				</text>

			<!-- СЦЕНАРИЙ 2: ВЫНУЖДЕННОЕ ИЗЛУЧЕНИЕ (B21) -->
			{:else if process === 'stimulated'}
				<!-- Входящий фотон-провокатор -->
				<path
					d="M 42 115 Q 55 102 68 115 T 94 115 T 120 115 T 146 115 T 172 115 T 218 115"
					fill="none"
					stroke={currentFreq.color}
					stroke-width="2.4"
					marker-end="url(#arrow-einstein)"
				/>
				<text x="120" y="96" text-anchor="middle" fill={currentFreq.color} font-size="9" font-weight="600">
					Внешний фотон hν
				</text>

				<!-- Падение электрона вниз -->
				<circle cx="290" cy="68" r="6" fill="var(--w-text-muted)" opacity="0.45" />
				<line
					x1="290"
					y1="78"
					x2="290"
					y2="150"
					stroke="var(--w-accent)"
					stroke-width="2.2"
					stroke-dasharray="4 3"
					marker-end="url(#arrow-jump)"
				/>
				<circle cx="290" cy="162" r="7.5" fill="var(--w-accent)" />
				<text x="276" y="118" text-anchor="end" fill="var(--w-accent)" font-size="9.5" font-weight="700">
					B₂₁: сброс
				</text>

				<!-- Два фотона-близнеца вправо (эффект лазера) -->
				<path
					d="M 332 103 Q 345 90 358 103 T 384 103 T 410 103 T 436 103 T 462 103 T 526 103"
					fill="none"
					stroke={currentFreq.color}
					stroke-width="2.4"
					marker-end="url(#arrow-einstein)"
				/>
				<path
					d="M 332 127 Q 345 114 358 127 T 384 127 T 410 127 T 436 127 T 462 127 T 526 127"
					fill="none"
					stroke={currentFreq.color}
					stroke-width="2.4"
					marker-end="url(#arrow-einstein)"
				/>
				<text x="488" y="88" text-anchor="middle" fill={currentFreq.color} font-size="9" font-weight="700">
					2 фотона-близнеца!
				</text>
				<text x="488" y="144" text-anchor="middle" fill="var(--w-text-muted)" font-size="8">
					(основа лазера)
				</text>

			<!-- СЦЕНАРИЙ 3: СПОНТАННОЕ ИЗЛУЧЕНИЕ (A21) -->
			{:else}
				<text x="115" y="112" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.8">
					Внешних фотонов нет
				</text>
				<text x="115" y="125" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.2">
					(полная темнота)
				</text>

				<!-- Самопроизвольный прыжок электрона вниз -->
				<circle cx="290" cy="68" r="6" fill="var(--w-text-muted)" opacity="0.45" />
				<line
					x1="290"
					y1="78"
					x2="290"
					y2="150"
					stroke="var(--w-accent)"
					stroke-width="2.2"
					stroke-dasharray="4 3"
					marker-end="url(#arrow-jump)"
				/>
				<circle cx="290" cy="162" r="7.5" fill="var(--w-accent)" />
				<text x="276" y="114" text-anchor="end" fill="var(--w-accent)" font-size="9.5" font-weight="700">
					A₂₁: сам по себе!
				</text>
				<text x="276" y="126" text-anchor="end" fill="var(--w-text-muted)" font-size="8">
					({currentFreq.lifetime})
				</text>

				<!-- Вылетающий под случайным углом фотон -->
				<g transform="translate(320, 115) rotate({spontaneousAngle})">
					<path
						d="M 0 0 Q 12 -12 24 0 T 48 0 T 72 0 T 96 0 T 124 0"
						fill="none"
						stroke={currentFreq.color}
						stroke-width="2.5"
						marker-end="url(#arrow-einstein)"
					/>
				</g>
				<text x="488" y="178" text-anchor="middle" fill={currentFreq.color} font-size="8.6" font-weight="600">
					Случайный момент и угол 🎲
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{footerInfo.title}.</b> {footerInfo.text}
		</div>
	</div>
</div>

