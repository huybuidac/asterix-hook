import { buildModule } from '@nomicfoundation/hardhat-ignition/modules';
import AsterixTreasury from './AsterixTreasury.js';

const UpgradeTestnetModule = buildModule('UpgradeTestnetModule', (m) => {
  const { treasury } = m.useModule(AsterixTreasury);

  const treasuryImpv2 = m.contract('AsterixTreasury', [], { id: 'AsterixTreasuryImpv2' });
  m.call(treasury, 'upgradeToAndCall', [treasuryImpv2, '0x'], { id: 'UpgradeAsterixTreasuryImpv2' });

  const treasuryImpv3 = m.contract('AsterixTreasury', [], { id: 'AsterixTreasuryImpv3' });
  m.call(treasury, 'upgradeToAndCall', [treasuryImpv3, '0x'], { id: 'UpgradeAsterixTreasuryImpv3' });

  const treasuryImpv4 = m.contract('AsterixTreasury', [], { id: 'AsterixTreasuryImpv4' });
  m.call(treasury, 'upgradeToAndCall', [treasuryImpv4, '0x'], { id: 'UpgradeAsterixTreasuryImpv4' });

  return {};
});

export default UpgradeTestnetModule;
