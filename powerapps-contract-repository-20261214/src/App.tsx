import { useEffect, useMemo, useRef, useState } from 'react'
import type { ChangeEvent } from 'react'
import './App.css'
import { ContractExhibitsService } from './generated/services/ContractExhibitsService'
import { SharePointService } from './generated/services/SharePointService'
import type { ContractExhibitsRead } from './generated/models/ContractExhibitsModel'

const SITE_URL = 'https://enchantedrock.sharepoint.com/sites/ProjectManagement'
const LIBRARY_NAME = 'Contract Exhibits'

function documentName(document: ContractExhibitsRead) {
  return document['{FilenameWithExtension}'] ?? document.Title ?? document['{Name}'] ?? 'Untitled document'
}

function documentPath(document: ContractExhibitsRead) {
  return document['{FullPath}'] ?? document['{Path}'] ?? ''
}

function formatDate(value?: string) {
  if (!value) return 'Unknown'
  const date = new Date(value)
  return Number.isNaN(date.getTime()) ? value : date.toLocaleDateString()
}

function getErrorMessage(error: unknown) {
  if (error instanceof Error) return error.message
  return 'The SharePoint request failed. Check your connection and try again.'
}

function App() {
  const [documents, setDocuments] = useState<ContractExhibitsRead[]>([])
  const [query, setQuery] = useState('')
  const [selectedDocument, setSelectedDocument] = useState<ContractExhibitsRead>()
  const [isLoading, setIsLoading] = useState(true)
  const [isUploading, setIsUploading] = useState(false)
  const [error, setError] = useState('')
  const fileInputRef = useRef<HTMLInputElement>(null)

  const loadDocuments = async () => {
    setIsLoading(true)
    setError('')
    try {
      const result = await ContractExhibitsService.getAll({
        top: 500,
        orderBy: ['Modified desc'],
      })
      if (result.error) throw new Error(String(result.error))
      const loadedDocuments = result.data ?? []
      setDocuments(loadedDocuments)
      setSelectedDocument((current) =>
        current ? loadedDocuments.find((item) => item.ID === current.ID) : loadedDocuments[0],
      )
    } catch (requestError) {
      setError(getErrorMessage(requestError))
    } finally {
      setIsLoading(false)
    }
  }

  useEffect(() => {
    void loadDocuments()
  }, [])

  const filteredDocuments = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase()
    if (!normalizedQuery) return documents
    return documents.filter((document) =>
      [documentName(document), document.Title, documentPath(document), document.OData__ExtendedDescription]
        .filter(Boolean)
        .some((value) => value!.toLowerCase().includes(normalizedQuery)),
    )
  }, [documents, query])

  const handleUpload = async (event: ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0]
    event.target.value = ''
    if (!file) return

    setIsUploading(true)
    setError('')
    try {
      const body = await new Promise<string>((resolve, reject) => {
        const reader = new FileReader()
        reader.onerror = () => reject(new Error('The selected file could not be read.'))
        reader.onload = () => {
          const value = String(reader.result)
          resolve(value.includes(',') ? value.slice(value.indexOf(',') + 1) : value)
        }
        reader.readAsDataURL(file)
      })
      const result = await SharePointService.CreateFile(SITE_URL, LIBRARY_NAME, file.name, body, true)
      if (result.error) throw new Error(String(result.error))
      await loadDocuments()
    } catch (uploadError) {
      setError(getErrorMessage(uploadError))
    } finally {
      setIsUploading(false)
    }
  }

  const openDocument = (document: ContractExhibitsRead) => {
    const link = document['{Link}']
    if (link) window.open(link, '_blank', 'noopener,noreferrer')
  }

  return (
    <div className="app-shell">
      <header className="topbar">
        <div className="brand">
          <div className="brand-mark">CR</div>
          <div>
            <p className="eyebrow">Project Management</p>
            <h1>Contract Repository</h1>
          </div>
        </div>
        <div className="connection-status">
          <span className="status-dot" />
          Connected to SharePoint
        </div>
      </header>

      <main className="workspace">
        <section className="welcome-panel">
          <div>
            <p className="eyebrow">Contract Exhibits</p>
            <h2>Find the document you need.</h2>
            <p className="subheading">
              Browse and manage files from the Project Management SharePoint library.
            </p>
          </div>
          <div className="hero-actions">
            <button className="button button-primary" onClick={() => fileInputRef.current?.click()} disabled={isUploading}>
              {isUploading ? 'Uploading…' : 'Upload document'}
            </button>
            <input ref={fileInputRef} className="file-input" type="file" onChange={handleUpload} />
          </div>
        </section>

        <section className="metrics" aria-label="Repository summary">
          <div className="metric-card">
            <span className="metric-label">Documents</span>
            <strong>{documents.length}</strong>
            <span className="metric-note">in Contract Exhibits</span>
          </div>
          <div className="metric-card">
            <span className="metric-label">Search results</span>
            <strong>{filteredDocuments.length}</strong>
            <span className="metric-note">{query ? 'matching your search' : 'all available files'}</span>
          </div>
          <div className="metric-card">
            <span className="metric-label">Last refreshed</span>
            <strong>{isLoading ? '…' : 'Ready'}</strong>
            <span className="metric-note">SharePoint metadata</span>
          </div>
        </section>

        {error && (
          <div className="alert" role="alert">
            <strong>Could not update the repository.</strong>
            <span>{error}</span>
            <button className="text-button" onClick={() => void loadDocuments()}>Retry</button>
          </div>
        )}

        <section className="repository-grid">
          <div className="document-panel">
            <div className="panel-heading">
              <div>
                <h3>Documents</h3>
                <p>Search by filename, title, folder, or description.</p>
              </div>
              <button className="refresh-button" onClick={() => void loadDocuments()} disabled={isLoading} aria-label="Refresh documents">
                ↻
              </button>
            </div>
            <label className="search-box">
              <span aria-hidden="true">⌕</span>
              <input
                type="search"
                placeholder="Search contracts and exhibits"
                value={query}
                onChange={(event) => setQuery(event.target.value)}
              />
            </label>

            <div className="document-list">
              {isLoading && <div className="empty-state">Loading documents from SharePoint…</div>}
              {!isLoading && !filteredDocuments.length && (
                <div className="empty-state">
                  <strong>No documents found</strong>
                  <span>{query ? 'Try a different search term.' : 'Upload the first document to this library.'}</span>
                </div>
              )}
              {filteredDocuments.map((document) => {
                const isSelected = selectedDocument?.ID === document.ID
                return (
                  <button
                    className={`document-row ${isSelected ? 'selected' : ''}`}
                    key={document.ID ?? documentName(document)}
                    onClick={() => setSelectedDocument(document)}
                  >
                    <span className="file-icon">{documentName(document).toLowerCase().endsWith('.pdf') ? 'PDF' : 'DOC'}</span>
                    <span className="document-copy">
                      <strong>{documentName(document)}</strong>
                      <span>{documentPath(document) || 'Contract Exhibits'}</span>
                    </span>
                    <span className="document-date">{formatDate(document.Modified)}</span>
                  </button>
                )
              })}
            </div>
          </div>

          <aside className="details-panel">
            {selectedDocument ? (
              <>
                <div className="details-icon">
                  {documentName(selectedDocument).toLowerCase().endsWith('.pdf') ? 'PDF' : 'DOC'}
                </div>
                <p className="eyebrow">Selected document</p>
                <h3>{documentName(selectedDocument)}</h3>
                <dl className="document-details">
                  <div><dt>Modified</dt><dd>{formatDate(selectedDocument.Modified)}</dd></div>
                  <div><dt>Created</dt><dd>{formatDate(selectedDocument.Created)}</dd></div>
                  <div><dt>Location</dt><dd>{documentPath(selectedDocument) || LIBRARY_NAME}</dd></div>
                  <div><dt>Version</dt><dd>{selectedDocument['{VersionNumber}'] ?? '—'}</dd></div>
                </dl>
                {selectedDocument.OData__ExtendedDescription && (
                  <p className="description">{selectedDocument.OData__ExtendedDescription}</p>
                )}
                <button className="button button-secondary" onClick={() => openDocument(selectedDocument)} disabled={!selectedDocument['{Link}']}>
                  Open in SharePoint
                </button>
              </>
            ) : (
              <div className="empty-details">
                <div className="details-icon">—</div>
                <h3>Select a document</h3>
                <p>Choose a file from the list to see its details and open it in SharePoint.</p>
              </div>
            )}
          </aside>
        </section>
      </main>
    </div>
  )
}

export default App
