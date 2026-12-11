import React from 'react';
import { AppProvider, useApp } from './context/AppContext';
import { BottomNav } from './components/BottomNav';
import { PlaceDetailModal } from './components/PlaceDetailModal';
import { SavedDrawer } from './components/SavedDrawer';
import { ExploreView } from './views/ExploreView';
import { SouqView } from './views/SouqView';
import { GuideView } from './views/GuideView';
import { TripsView } from './views/TripsView';
import { SosView } from './views/SosView';

const AtharShell: React.FC = () => {
  const { activeTab, selectedPoi, setSelectedPoi } = useApp();

  return (
    <div className="min-h-dvh w-full flex justify-center bg-[#E4D5BA]">
      {/* Mobile-first PWA frame: edge-to-edge on phones, centered sunlit glass canvas on desktop */}
      <main className="relative w-full max-w-[430px] min-h-dvh athar-shell-bg shadow-[0_0_60px_rgba(74,52,20,0.18)] overflow-x-hidden">
        {activeTab === 'explore' && <ExploreView />}
        {activeTab === 'souq' && <SouqView />}
        {activeTab === 'guide' && <GuideView />}
        {activeTab === 'trips' && <TripsView />}
        {activeTab === 'sos' && <SosView />}

        <BottomNav />

        {selectedPoi && (
          <PlaceDetailModal poi={selectedPoi} onClose={() => setSelectedPoi(null)} />
        )}

        <SavedDrawer />
      </main>
    </div>
  );
};

export function App() {
  return (
    <AppProvider>
      <AtharShell />
    </AppProvider>
  );
}

export default App;
